import AVFoundation
import Foundation

/// Acoustic guitar synth: filtered-pick Karplus-Strong strings, body resonance, and a metronome click.
final class GuitarAudioEngine: @unchecked Sendable {
    static let shared = GuitarAudioEngine()

    private let engine = AVAudioEngine()
    private let sampleRate: Double = 44_100
    private var source: AVAudioSourceNode?
    private let lock = NSLock()

    private var voices: [KSVoice] = (0..<6).map { _ in KSVoice() }
    private var body = BodyFilter()
    private var clickSamples: Int = 0
    private var clickFreq: Double = 1_000
    private var scheduled: [(frame: Int64, string: Int, freq: Double, amp: Float, muted: Bool)] = []
    private var frameCursor: Int64 = 0
    private var started = false
    private let pans: [Float] = [-0.42, -0.24, -0.08, 0.08, 0.24, 0.4]

    private init() {}

    func start() {
        lock.lock()
        defer { lock.unlock() }
        guard !started else { return }
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let left = abl[0].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            let right = abl.count > 1 ? abl[1].mData?.assumingMemoryBound(to: Float.self) : left
            self.render(left: left, right: right ?? left, frames: Int(frameCount))
            return noErr
        }
        source = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.92
        do {
            try engine.start()
            started = true
        } catch {
            started = false
        }
    }

    func stopAll() {
        lock.lock()
        scheduled.removeAll()
        voices = (0..<6).map { _ in KSVoice() }
        body = BodyFilter()
        clickSamples = 0
        lock.unlock()
    }

    func strum(_ notes: [(string: Int, midi: Int)], upward: Bool, velocity: Float, spreadMs: Double) {
        start()
        let ordered = upward ? Array(notes.reversed()) : notes
        lock.lock()
        let now = frameCursor
        let spread = Int64(sampleRate * spreadMs / 1000)
        for (index, note) in ordered.enumerated() {
            let freq = frequency(note.midi)
            let string = max(0, min(5, note.string))
            scheduled.append((now + Int64(index) * spread, string, freq, velocity, false))
        }
        lock.unlock()
    }

    func pluckChord(_ midi: [Int], velocity: Float = 0.72, spreadMs: Double = 12) {
        let notes = midi.enumerated().map { (string: min(5, $0.offset), midi: $0.element) }
        strum(notes, upward: false, velocity: velocity, spreadMs: spreadMs)
    }

    func pluck(string: Int, midi: Int, velocity: Float = 0.7) {
        start()
        lock.lock()
        scheduled.append((frameCursor, max(0, min(5, string)), frequency(midi), velocity, false))
        lock.unlock()
    }

    func mute(_ notes: [(string: Int, midi: Int)], velocity: Float) {
        start()
        lock.lock()
        let now = frameCursor
        for (index, note) in notes.enumerated() {
            scheduled.append((now + Int64(index) * Int64(sampleRate * 0.003), max(0, min(5, note.string)), frequency(note.midi), velocity, true))
        }
        lock.unlock()
    }

    func click(accent: Bool) {
        start()
        lock.lock()
        clickSamples = Int(sampleRate * 0.028)
        clickFreq = accent ? 1_240 : 860
        lock.unlock()
    }

    private func frequency(_ midi: Int) -> Double {
        440.0 * pow(2.0, (Double(midi) - 69.0) / 12.0)
    }

    private func render(left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, frames: Int) {
        lock.lock()
        defer {
            frameCursor += Int64(frames)
            lock.unlock()
        }
        for i in 0..<frames {
            let now = frameCursor + Int64(i)
            if !scheduled.isEmpty {
                var remaining: [(frame: Int64, string: Int, freq: Double, amp: Float, muted: Bool)] = []
                remaining.reserveCapacity(scheduled.count)
                for event in scheduled {
                    if event.frame <= now {
                        voices[event.string].pluck(freq: event.freq, sampleRate: sampleRate, amp: event.amp, muted: event.muted)
                    } else {
                        remaining.append(event)
                    }
                }
                scheduled = remaining
            }

            var dryL: Float = 0
            var dryR: Float = 0
            var mono: Float = 0
            for v in 0..<voices.count {
                let sample = voices[v].tick()
                mono += sample
                let pan = pans[v]
                dryL += sample * (0.72 - pan * 0.45)
                dryR += sample * (0.72 + pan * 0.45)
            }
            let colored = body.process(mono)
            var outL = dryL * 0.78 + colored * 0.34
            var outR = dryR * 0.78 + colored * 0.34
            if clickSamples > 0 {
                let env = Float(clickSamples) / Float(sampleRate * 0.028)
                let t = Double(clickSamples)
                let click = Float(sin(2 * Double.pi * clickFreq * t / sampleRate)) * 0.16 * env
                outL += click
                outR += click
                clickSamples -= 1
            }
            left[i] = softClip(outL * 0.72)
            right[i] = softClip(outR * 0.72)
        }
    }

    private func softClip(_ sample: Float) -> Float {
        tanh(sample)
    }
}

private struct KSVoice {
    private var buffer: [Float] = []
    private var index = 0
    private var fraction: Float = 0
    private var lowpass: Float = 0
    private var brightness: Float = 0.45
    private var decay: Float = 0.996
    private var last: Float = 0
    private var fade = 0
    private var fadeFrom: Float = 0

    private var noise: UInt32 = 0xA341316C

    mutating func pluck(freq: Double, sampleRate: Double, amp: Float, muted: Bool) {
        fadeFrom = last
        fade = 64
        brightness = muted ? 0.22 : min(0.72, 0.34 + amp * 0.38)
        // The one-pole loop filter delays the wave. Shorten the string so the pitch stays true.
        let loopDelay = (1 - Double(brightness)) / Double(max(brightness, 0.15))
        let delay = max(4.0, sampleRate / max(freq, 55) - loopDelay)
        // Linear interpolation reads the next sample, which shortens the loop by `fraction`.
        // Size the buffer one sample long so the sounding pitch stays in tune.
        let length = max(4, Int(delay.rounded(.down)) + 1)
        fraction = Float(1 - (delay - Double(length - 1)))
        if fraction > 1 { fraction = 1 }
        if fraction < 0 { fraction = 0 }
        buffer = Array(repeating: 0, count: length)
        index = 0
        lowpass = 0

        let tone = muted ? 0.18 : min(0.82, 0.28 + amp * 0.55)
        var previous: Float = 0
        for i in 0..<buffer.count {
            let white = nextNoise()
            previous += tone * (white - previous)
            buffer[i] = previous * amp * (muted ? 0.55 : 1)
        }
        let pick = max(1, length / 5)
        if buffer.count > pick {
            for i in stride(from: buffer.count - 1, through: pick, by: -1) {
                buffer[i] -= 0.46 * buffer[i - pick]
            }
        }

        let ring = muted ? 0.08 : (freq < 140 ? 3.8 : (freq < 260 ? 2.8 : 1.9))
        decay = Float(pow(0.001, 1.0 / (ring * sampleRate)))
    }

    mutating func tick() -> Float {
        guard buffer.count > 2 else { return 0 }
        let next = (index + 1) % buffer.count
        let sample = buffer[index] * (1 - fraction) + buffer[next] * fraction
        lowpass += brightness * (sample - lowpass)
        buffer[index] = lowpass * decay
        index = next
        var output = sample
        if fade > 0 {
            let mix = Float(fade) / 64
            output = output * (1 - mix) + fadeFrom * mix
            fade -= 1
        }
        last = output
        return output
    }

    private mutating func nextNoise() -> Float {
        noise = noise &* 1664525 &+ 1013904223
        return Float(Int32(bitPattern: noise)) / Float(Int32.max)
    }
}

private struct BodyFilter {
    private var low: Float = 0
    private var air: Float = 0
    private var r1 = Resonator(freq: 102, q: 4.2, sampleRate: 44_100)
    private var r2 = Resonator(freq: 198, q: 5.0, sampleRate: 44_100)
    private var r3 = Resonator(freq: 392, q: 3.4, sampleRate: 44_100)

    mutating func process(_ input: Float) -> Float {
        low += 0.08 * (input - low)
        air += 0.35 * (input - air)
        let body = r1.process(low) * 0.55 + r2.process(low) * 0.32 + r3.process(air) * 0.18
        return body
    }
}

private struct Resonator {
    private var x1: Float = 0
    private var x2: Float = 0
    private var y1: Float = 0
    private var y2: Float = 0
    private let b0: Float
    private let b2: Float
    private let a1: Float
    private let a2: Float

    init(freq: Double, q: Double, sampleRate: Double) {
        let omega = 2 * Double.pi * freq / sampleRate
        let alpha = sin(omega) / (2 * q)
        let a0 = Float(1 + alpha)
        b0 = Float(alpha) / a0
        b2 = -b0
        a1 = Float(-2 * cos(omega)) / a0
        a2 = Float(1 - alpha) / a0
    }

    mutating func process(_ x: Float) -> Float {
        let y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = x
        y2 = y1
        y1 = y
        return y
    }
}

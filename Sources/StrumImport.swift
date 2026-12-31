import AppKit
import Foundation
import Vision

struct ImportedStrum {
    var title: String
    var picked: Bool
    var bpm: Int?
    var slots: [StrumSlot]
    var bars: Int
    var firstVerseOnly: Bool
    var restOfSong: Bool
}

enum StrumImport {
    static func patterns(in text: String) -> [ImportedStrum] {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var found: [ImportedStrum] = []
        var index = 0
        while index < lines.count {
            let line = lines[index].trimmingCharacters(in: .whitespaces)
            if isPatternTitle(line) || line.lowercased().contains("strumming pattern") {
                var title = line
                var cursor = index + 1
                if line.lowercased().contains("strumming pattern"), cursor < lines.count, isPatternTitle(lines[cursor]) {
                    title = lines[cursor].trimmingCharacters(in: .whitespaces)
                    cursor += 1
                }
                var strokeLine = ""
                while cursor < lines.count, cursor < index + 6 {
                    let candidate = lines[cursor].trimmingCharacters(in: .whitespaces)
                    if let strokes = strokeTokens(candidate), strokes.count >= 4 {
                        strokeLine = candidate
                        break
                    }
                    if isPatternTitle(candidate) || candidate.lowercased().hasPrefix("[") { break }
                    cursor += 1
                }
                if let slots = slots(fromStrokeLine: strokeLine), !slots.isEmpty {
                    var pattern = makePattern(title: title, slots: slots)
                    if pattern.bpm == nil {
                        let window = lines[index..<min(lines.count, index + 4)].joined(separator: " ")
                        pattern.bpm = bpm(in: window)
                    }
                    found.append(pattern)
                }
                index = max(index + 1, cursor)
                continue
            }
            index += 1
        }
        return found
    }

    static func patterns(on image: CGImage) -> [ImportedStrum] {
        let pieces = recognize(image)
        guard !pieces.isEmpty else { return [] }
        let lines = groupedLines(pieces)
        var found: [ImportedStrum] = []
        for (lineIndex, line) in lines.enumerated() {
            let title = line.map(\.text).joined(separator: " ")
            guard isPatternTitle(title) else { continue }
            let titleY = line.map(\.y).reduce(0, +) / CGFloat(line.count)
            let titleHeight = line.map(\.height).max() ?? 0.016
            let subtitle = patternSubtitle(lines: lines, after: lineIndex)
            let anchorY = subtitle?.y ?? titleY
            let anchorHeight = subtitle?.height ?? titleHeight
            let nextTitleY = lines[(lineIndex + 1)...].compactMap { candidate -> CGFloat? in
                let text = candidate.map(\.text).joined(separator: " ")
                guard isPatternTitle(text) || text.lowercased().hasPrefix("[") else { return nil }
                return candidate.map(\.y).reduce(0, +) / CGFloat(candidate.count)
            }.first ?? (anchorY - 0.11)
            // Stop above the next heading so one pattern cannot steal the next row of arrows.
            let floor = max(0, nextTitleY + 0.012)
            // A scope line such as "WHOLE SONG 86 bpm" sits between the heading and the arrows.
            let scanTop = anchorY - anchorHeight * 0.7
            let arrows = arrows(in: image, below: scanTop, above: floor)
            guard arrows.count >= 4 else { continue }
            let counts = countMarks(lines: lines, below: anchorY, above: floor)
            let slots = slots(arrows: arrows, counts: counts)
            guard slots.count >= 4 else { continue }
            let named = subtitle?.text ?? title
            var pattern = makePattern(title: named, slots: slots)
            if pattern.bpm == nil { pattern.bpm = bpm(in: title) ?? subtitle.flatMap { bpm(in: $0.text) } }
            found.append(pattern)
        }
        return found
    }

    static func apply(_ patterns: [ImportedStrum], to song: inout Song) {
        guard !patterns.isEmpty else { return }
        let main = patterns.first(where: \.restOfSong) ?? patterns.last!
        song.customStrum = pattern(from: main, name: main.title)
        if let bpm = main.bpm { song.bpm = bpm }
        song.strumID = "imported-chart"

        for index in song.sections.indices {
            let sectionName = song.sections[index].name.lowercased()
            let chosen: ImportedStrum
            if let verse = patterns.first(where: \.firstVerseOnly), isFirstVerse(sectionName) {
                chosen = verse
            } else {
                chosen = main
            }
            song.sections[index].strumSlots = chosen.slots
            song.sections[index].strumBars = chosen.bars
            song.sections[index].sectionBPM = chosen.bpm
            song.sections[index].picked = chosen.picked
            if chosen.picked {
                song.sections[index].tab = pickingTab(for: song.sections[index], capo: song.capo)
            }
        }
        for index in song.sections.indices {
            song.sections[index].lyrics.removeAll { line in
                line.chordLine.trimmingCharacters(in: .whitespaces).isEmpty && isStrumDebris(line.lyric)
            }
        }
        if song.sections.count > 1, song.sections[0].name == "Chart" {
            let hasVerse = song.sections.dropFirst().contains { $0.name.lowercased().contains("verse") || !$0.lyrics.isEmpty }
            if hasVerse { song.sections.removeFirst() }
        }
    }

    private static func isStrumDebris(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return false }
        if trimmed.range(of: #"^[eEbBgGdDaA]\s*\|"#, options: .regularExpression) != nil { return false }
        if trimmed.hasPrefix("[") || trimmed.lowercased().hasPrefix("verse") || trimmed.lowercased().hasPrefix("chorus") { return false }
        if isStrumNoise(trimmed) { return true }
        let words = trimmed.split(whereSeparator: \.isWhitespace)
        let realWords = words.filter { word in
            word.count >= 3 && word.allSatisfy(\.isLetter)
        }
        if TranscriptionImporter.isChordLine(trimmed) { return false }
        let digits = trimmed.filter(\.isNumber).count
        return realWords.isEmpty && (digits >= 1 || trimmed.contains("&") || trimmed.contains("↓") || trimmed.contains("↑"))
    }

    static func looksLikeStrumDebris(_ line: String) -> Bool {
        isStrumDebris(line)
    }

    static func isStrumNoise(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        if lower.contains("strumming pattern") || isPatternTitle(trimmed) { return true }
        if strokeTokens(trimmed) != nil { return true }
        if isCountLine(trimmed) { return true }
        if trimmed.range(of: #"^[↓↑xX.\-–—\s|&0-9]+$"#, options: .regularExpression) != nil, trimmed.contains(where: { "↓↑".contains($0) }) {
            return true
        }
        return false
    }

    static func pickingTab(for section: SongSection, capo: Int) -> [TabBar] {
        let chords = section.chords.isEmpty ? [ChordHit(name: "G", beats: 4)] : section.chords
        return chords.enumerated().map { barIndex, hit in
            let shape = ChordLibrary.shape(named: hit.name)
            let voiced = shape.frets.enumerated().compactMap { string, fret -> (Int, Int)? in
                guard let fret else { return nil }
                return (string, fret)
            }
            let cycle = voiced.isEmpty ? [(0, 0)] : voiced
            var notes: [TabNote] = []
            for step in 0..<8 {
                let choice = cycle[step % cycle.count]
                // string 1 is high E in the tab staff. Shape arrays run low E to high E.
                let tabString = 6 - choice.0
                notes.append(TabNote(string: tabString, fret: choice.1, eighths: 0.5))
            }
            let sounding = capo > 0 ? "  capo \(capo)" : ""
            return TabBar(label: "\(section.name) \(barIndex + 1)  \(hit.name)\(sounding)", notes: notes)
        }
    }

    private static func makePattern(title: String, slots: [StrumSlot]) -> ImportedStrum {
        let lower = title.lowercased()
        let bars = slots.count >= 16 && slots.count % 8 == 0 ? slots.count / 8 : 1
        return ImportedStrum(
            title: cleanTitle(title),
            picked: lower.contains("pick"),
            bpm: bpm(in: title),
            slots: slots,
            bars: max(1, bars),
            firstVerseOnly: lower.contains("first verse") || (lower.contains("verse") && lower.contains("pick")),
            restOfSong: lower.contains("rest of song") || lower.contains("main pattern") || lower.contains("whole song")
        )
    }

    private static func pattern(from imported: ImportedStrum, name: String) -> StrumPattern {
        StrumPattern(
            id: "imported-chart",
            name: name,
            family: "Imported",
            timeSignature: "4/4",
            suggestedBPM: imported.bpm ?? 90,
            level: .intermediate,
            summary: "",
            coach: "",
            slots: imported.slots,
            bars: imported.bars
        )
    }

    private static func isFirstVerse(_ name: String) -> Bool {
        name.contains("verse 1") || name == "verse" || name.hasPrefix("verse 1")
    }

    private static func isPatternTitle(_ line: String) -> Bool {
        let lower = line.lowercased()
        if lower.contains("strumming pattern") { return true }
        if lower.contains("first verse") && (lower.contains("pick") || lower.contains("bpm")) { return true }
        if lower.contains("rest of song") || lower.contains("main pattern") || lower.contains("whole song") { return true }
        if lower.hasPrefix("pattern") && (lower.contains("bpm") || lower.contains("strum")) { return true }
        return false
    }

    private static func cleanTitle(_ title: String) -> String {
        title.replacingOccurrences(of: #"\s+\d+\s*bpm"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func patternSubtitle(lines: [[Mark]], after lineIndex: Int) -> (text: String, y: CGFloat, height: CGFloat)? {
        var cursor = lineIndex + 1
        var seen = 0
        while cursor < lines.count, seen < 3 {
            let line = lines[cursor]
            let text = line.map(\.text).joined(separator: " ")
            if isPatternTitle(text) || text.lowercased().hasPrefix("[") { return nil }
            if isCountLine(text) || looksLikeStrumDebris(text) { return nil }
            if text.filter(\.isLetter).count >= 3 {
                let lower = text.lowercased()
                let scope = lower.contains("whole song") || lower.contains("bpm") || lower.contains("pattern")
                guard scope else { return nil }
                let y = line.map(\.y).reduce(0, +) / CGFloat(line.count)
                let height = line.map(\.height).max() ?? 0.012
                return (text, y, height)
            }
            cursor += 1
            seen += 1
        }
        return nil
    }

    private static func bpm(in title: String) -> Int? {
        guard let match = title.range(of: #"(\d{2,3})\s*bpm"#, options: [.regularExpression, .caseInsensitive]) else { return nil }
        let digits = title[match].filter(\.isNumber)
        return Int(digits)
    }

    private static func strokeTokens(_ line: String) -> [String]? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let compact = trimmed.replacingOccurrences(of: " ", with: "")
        let allowed = CharacterSet(charactersIn: "DdUuXx.·-↓↑|")
        guard compact.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        let strokes = compact.filter { "DdUuXx.·↓↑".contains($0) }
        guard strokes.count >= 4 else { return nil }
        return strokes.map(String.init)
    }

    private static func slots(fromStrokeLine line: String) -> [StrumSlot]? {
        guard let tokens = strokeTokens(line) else { return nil }
        let counts = tokens.count >= 16
            ? ["1", "&", "2", "&", "3", "&", "4", "&", "5", "&", "6", "&", "7", "&", "8", "&"]
            : ["1", "&", "2", "&", "3", "&", "4", "&"]
        return tokens.enumerated().map { index, token in
            let stroke: StrumStroke
            switch token {
            case "D", "d", "↓": stroke = .down
            case "U", "u", "↑": stroke = .up
            case "X", "x": stroke = .mute
            default: stroke = .rest
            }
            let count = index < counts.count ? counts[index] : "\(index + 1)"
            return StrumSlot(count: count, stroke: stroke, accent: count == "1" || count == "5")
        }
    }

    private static func isCountLine(_ line: String) -> Bool {
        let compact = line.replacingOccurrences(of: " ", with: "")
        guard compact.count >= 4 else { return false }
        return compact.range(of: #"^[0-9&+]+$"#, options: .regularExpression) != nil && compact.contains("&")
    }

    private struct Mark {
        var x: CGFloat
        var y: CGFloat
        var height: CGFloat
        var text: String
    }

    private struct Arrow {
        var x: CGFloat
        var down: Bool
    }

    private static func recognize(_ image: CGImage) -> [Mark] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try? VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
            let box = observation.boundingBox
            return Mark(x: box.midX, y: box.midY, height: box.height, text: text)
        }
    }

    private static func groupedLines(_ pieces: [Mark]) -> [[Mark]] {
        let ordered = pieces.sorted { $0.y > $1.y }
        var lines: [[Mark]] = []
        for piece in ordered {
            if var last = lines.last, let anchor = last.first, abs(anchor.y - piece.y) < 0.012 {
                last.append(piece)
                lines[lines.count - 1] = last.sorted { $0.x < $1.x }
            } else {
                lines.append([piece])
            }
        }
        return lines
    }

    private static func countMarks(lines: [[Mark]], below titleY: CGFloat, above floor: CGFloat) -> [Mark] {
        var marks: [Mark] = []
        for line in lines {
            guard let y = line.first?.y, y < titleY - 0.01, y > floor else { continue }
            for piece in line {
                let tokens = piece.text.split(whereSeparator: \.isWhitespace).map(String.init)
                if tokens.count > 1, tokens.allSatisfy({ $0 == "&" || Int($0) != nil }) {
                    for (offset, token) in tokens.enumerated() {
                        marks.append(Mark(x: piece.x + CGFloat(offset) * 0.01, y: piece.y, height: piece.height, text: token))
                    }
                } else if piece.text == "&" || Int(piece.text) != nil {
                    marks.append(piece)
                }
            }
        }
        let cleaned = marks.filter { $0.text == "&" || (Int($0.text) ?? 99) <= 8 }
        let beats = Set(cleaned.compactMap { Int($0.text) })
        guard cleaned.contains(where: { $0.text == "&" }), beats.count >= 4 else { return [] }
        return cleaned.sorted { $0.x < $1.x }
    }

    private static func slots(arrows: [Arrow], counts: [Mark]) -> [StrumSlot] {
        let ordered = arrows.sorted { $0.x < $1.x }
        if counts.count >= 4 {
            var slots: [StrumSlot] = []
            for count in counts {
                let nearest = ordered.min { abs($0.x - count.x) < abs($1.x - count.x) }
                let stroke: StrumStroke
                if let nearest, abs(nearest.x - count.x) < 0.018 {
                    stroke = nearest.down ? .down : .up
                } else {
                    stroke = .rest
                }
                slots.append(StrumSlot(count: count.text, stroke: stroke, accent: count.text == "1" || count.text == "5"))
            }
            if slots.filter({ $0.stroke != .rest }).count >= 4 { return slots }
        }

        let gaps = zip(ordered, ordered.dropFirst()).map { $1.x - $0.x }.filter { $0 > 0.004 }
        guard let step = gaps.min(), let first = ordered.first else { return [] }
        let span = (ordered.last!.x - first.x) / step
        let slotCount = max(ordered.count, Int(span.rounded()) + 1)
        let padded = slotCount >= 12 ? 16 : 8
        let labels = padded == 16
            ? ["1", "&", "2", "&", "3", "&", "4", "&", "5", "&", "6", "&", "7", "&", "8", "&"]
            : ["1", "&", "2", "&", "3", "&", "4", "&"]
        var strokes = Array(repeating: StrumStroke.rest, count: padded)
        for arrow in ordered {
            let index = Int(((arrow.x - first.x) / step).rounded())
            if strokes.indices.contains(index) {
                strokes[index] = arrow.down ? .down : .up
            }
        }
        return strokes.enumerated().map { index, stroke in
            StrumSlot(count: labels[index], stroke: stroke, accent: labels[index] == "1" || labels[index] == "5")
        }
    }

    private static func arrows(in image: CGImage, below titleY: CGFloat, above floorY: CGFloat) -> [Arrow] {
        guard let data = image.dataProvider?.data, let ptr = CFDataGetBytePtr(data) else { return [] }
        let width = image.width
        let height = image.height
        let bpp = max(1, image.bitsPerPixel / 8)
        let rowBytes = image.bytesPerRow
        // Vision y is from the bottom. Image rows are from the top.
        let top = max(0, Int((1 - titleY) * CGFloat(height)) + 4)
        let bottom = min(height - 1, Int((1 - max(0, floorY)) * CGFloat(height)))
        guard bottom - top > 12 else { return [] }

        func dark(_ x: Int, _ y: Int) -> Bool {
            let offset = y * rowBytes + x * bpp
            let r = ptr[offset]
            let g = bpp > 2 ? ptr[offset + 1] : r
            let b = bpp > 2 ? ptr[offset + 2] : r
            return Int(r) + Int(g) + Int(b) < 360
        }

        // Keep the arrow shafts only. Count glyphs and eighth-note brackets sit underneath.
        var arrowBottom = bottom
        var seenInk = false
        var blankRun = 0
        for y in top..<bottom {
            var run = 0
            var longest = 0
            var ink = 0
            for x in 0..<width {
                if dark(x, y) {
                    ink += 1
                    run += 1
                    longest = max(longest, run)
                } else {
                    run = 0
                }
            }
            if longest >= 18 {
                arrowBottom = y
                break
            }
            if ink > 2 {
                seenInk = true
                blankRun = 0
            } else if seenInk {
                blankRun += 1
                if blankRun >= 5 {
                    arrowBottom = y - blankRun + 1
                    break
                }
            }
        }
        guard arrowBottom - top > 12 else { return [] }

        var columnInk = Array(repeating: 0, count: width)
        for y in top..<arrowBottom {
            for x in 0..<width where dark(x, y) {
                columnInk[x] += 1
            }
        }
        var groups: [(Int, Int)] = []
        var start: Int?
        for x in 0..<width {
            if columnInk[x] > 2 {
                if start == nil { start = x }
            } else if let began = start {
                groups.append((began, x - 1))
                start = nil
            }
        }
        if let began = start { groups.append((began, width - 1)) }

        var merged: [(Int, Int)] = []
        for group in groups {
            if let last = merged.last, group.0 - last.1 < 4 {
                merged[merged.count - 1].1 = group.1
            } else {
                merged.append(group)
            }
        }

        var found: [Arrow] = []
        for group in merged {
            let w = group.1 - group.0 + 1
            guard w >= 3, w <= 36 else { continue }
            var minY = arrowBottom
            var maxY = top
            for y in top..<arrowBottom {
                for x in group.0...group.1 where dark(x, y) {
                    minY = min(minY, y)
                    maxY = max(maxY, y)
                }
            }
            let h = maxY - minY + 1
            guard h >= 16, h <= 110, h > w else { continue }
            var topWidth = 0
            var botWidth = 0
            for x in group.0...group.1 {
                if (minY..<min(arrowBottom, minY + 7)).contains(where: { dark(x, $0) }) { topWidth += 1 }
                if (max(top, maxY - 6)...maxY).contains(where: { dark(x, $0) }) { botWidth += 1 }
            }
            let down = botWidth >= topWidth
            found.append(Arrow(x: CGFloat(group.0 + group.1) / 2 / CGFloat(width), down: down))
        }
        return found
    }
}

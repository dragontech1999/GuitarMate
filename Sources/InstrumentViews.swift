import SwiftUI

struct ChordDiagramView: View {
    let shape: ChordShape
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(shape.name)
                    .font(.system(size: compact ? 13 : 16, weight: .bold))
                    .foregroundStyle(AppTheme.Accent.primary)
                Spacer()
                Text(shape.tabLine)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(AppTheme.Accent.selection)
            }
            Canvas { context, size in
                let left: CGFloat = 18
                let top: CGFloat = 16
                let gapX = (size.width - 36) / 5
                let gapY = (size.height - 28) / 4
                let start = shape.diagramStartFret
                if start == 0 {
                    var nut = Path()
                    nut.addRect(CGRect(x: left, y: top, width: gapX * 5, height: 4))
                    context.fill(nut, with: .color(AppTheme.Accent.primary))
                } else {
                    context.draw(
                        Text("\(start)").font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundColor(AppTheme.Text.secondaryColor),
                        at: CGPoint(x: 8, y: top + gapY * 0.5)
                    )
                }
                for fret in 0...4 {
                    var line = Path()
                    let y = top + CGFloat(fret) * gapY
                    line.move(to: CGPoint(x: left, y: y))
                    line.addLine(to: CGPoint(x: left + gapX * 5, y: y))
                    context.stroke(line, with: .color(.white.opacity(0.35)), lineWidth: start == 0 || fret > 0 ? 1 : 2)
                }
                for string in 0..<6 {
                    var line = Path()
                    let x = left + CGFloat(string) * gapX
                    line.move(to: CGPoint(x: x, y: top))
                    line.addLine(to: CGPoint(x: x, y: top + gapY * 4))
                    context.stroke(line, with: .color(.white.opacity(0.7)), lineWidth: 1.2)
                }
                for (string, fret) in shape.frets.enumerated() {
                    let x = left + CGFloat(string) * gapX
                    if fret == nil {
                        context.draw(Text("×").font(.system(size: 11, weight: .bold)).foregroundColor(AppTheme.Accent.pink),
                                     at: CGPoint(x: x, y: top - 10))
                    } else if fret == 0 {
                        let rect = CGRect(x: x - 5, y: top - 14, width: 10, height: 10)
                        context.stroke(Path(ellipseIn: rect), with: .color(AppTheme.Accent.lime), lineWidth: 1.4)
                    } else if let fret {
                        let position = start == 0 ? fret : fret - start + 1
                        let y = top + (CGFloat(position) - 0.5) * gapY
                        let rect = CGRect(x: x - 8, y: y - 8, width: 16, height: 16)
                        context.fill(Path(ellipseIn: rect), with: .color(AppTheme.Accent.selection))
                    }
                }
            }
            .frame(width: compact ? 132 : 220, height: compact ? 110 : 150)
        }
        .padding(10)
        .background(AppTheme.Background.raisedColor.opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(AppTheme.Border.subtleColor))
    }
}

struct TabStaffView: View {
    let bars: [TabBar]
    var activeBar: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(bars.enumerated()), id: \.offset) { index, bar in
                VStack(alignment: .leading, spacing: 4) {
                    Text(bar.label.uppercased())
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(index == activeBar ? AppTheme.Accent.amber : AppTheme.Accent.violet)
                    Text(ChartRenderer.asciiTab(bar))
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(AppTheme.Text.primaryColor)
                        .textSelection(.enabled)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.Background.baseColor.opacity(0.45), in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(index == activeBar ? AppTheme.Accent.amber : Color.clear))
            }
        }
    }
}

struct StrumGridView: View {
    let pattern: StrumPattern
    let currentSlot: Int
    var playing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(pattern.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.Accent.primary)
                Text(pattern.timeSignature)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(AppTheme.Accent.timecode)
                Spacer()
                Text(pattern.level.label.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(AppTheme.Accent.amber)
            }
            HStack(spacing: 6) {
                ForEach(Array(pattern.slots.enumerated()), id: \.offset) { index, slot in
                    VStack(spacing: 6) {
                        Text(glyph(slot.stroke))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(slot.accent ? AppTheme.Accent.amber : AppTheme.Accent.primary)
                        Text(slot.count)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(AppTheme.Text.secondaryColor)
                    }
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(index == currentSlot && playing ? AppTheme.Accent.selection.opacity(0.22) : AppTheme.Background.raisedColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(index == currentSlot && playing ? AppTheme.Accent.selection : AppTheme.Border.subtleColor)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                }
            }
        }
    }

    private func glyph(_ stroke: StrumStroke) -> String {
        switch stroke {
        case .down: "↓"
        case .up: "↑"
        case .mute: "x"
        case .rest: "·"
        case .bass: "♭"
        }
    }
}

struct TransportBar: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 12) {
            Button(store.isPlaying ? "Stop" : "Play") { store.togglePlay() }
                .buttonStyle(StudioButtonStyle(prominent: true))
                .keyboardShortcut(.space, modifiers: [])
            Toggle("Click", isOn: $store.metronomeOn)
                .toggleStyle(.checkbox)
                .foregroundStyle(AppTheme.Text.secondaryColor)
            Toggle("Loop", isOn: $store.loopSong)
                .toggleStyle(.checkbox)
                .foregroundStyle(AppTheme.Text.secondaryColor)
            Text("BPM")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppTheme.Text.tertiaryColor)
            Slider(value: $store.bpm, in: 48...160, step: 1)
                .frame(width: 160)
            Text("\(Int(store.bpm))")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppTheme.Accent.timecode)
                .frame(width: 36, alignment: .leading)
            Text("SPEED")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppTheme.Text.tertiaryColor)
            Slider(value: $store.speed, in: 0.5...1.2, step: 0.05)
                .frame(width: 110)
            Text(String(format: "%.0f%%", store.speed * 100))
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(AppTheme.Text.secondaryColor)
            Spacer()
            Text(store.currentBeatLabel)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundStyle(AppTheme.Accent.selection)
            Text(store.status)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(AppTheme.Text.tertiaryColor)
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(AppTheme.Background.raisedColor)
    }
}

struct ArtworkView: View {
    let name: String
    var fill = true
    var body: some View {
        Group {
            if let image = Artwork.image(name) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: fill ? .fill : .fit)
            } else {
                AppTheme.Background.prominentColor
            }
        }
    }
}

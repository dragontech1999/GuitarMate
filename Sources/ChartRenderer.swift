import AppKit
import Foundation

enum ChartRenderer {
    static let width = 3840
    static let height = 2160

    static func render(song: Song, strum: StrumPattern) -> Data? {
        renderBitmap { ctx in
            drawBackground(ctx)
            drawHeader(song: song, strum: strum)
            drawSections(song: song)
        }
    }

    static func renderAtlas() -> Data? {
        renderBitmap { ctx in
            drawBackground(ctx)
            let title = "OPEN CHORD ATLAS" as NSString
            title.draw(at: NSPoint(x: 140, y: 2000), withAttributes: attrs(64, weight: .bold, color: cream))
            let names = ["C", "D", "E", "G", "A", "Am", "Em", "Dm", "F", "Bm"]
            for (i, name) in names.enumerated() {
                let col = i % 5
                let row = i / 5
                let x = 160 + col * 740
                let y = 1180 - row * 900
                drawChordBox(ChordLibrary.shape(named: name), in: CGRect(x: x, y: y, width: 680, height: 820), large: true)
            }
        }
    }

    private static func renderBitmap(_ draw: (CGContext) -> Void) -> Data? {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }
        rep.size = NSSize(width: width, height: height)
        guard let graphics = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics
        draw(graphics.cgContext)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }

    private static func drawBackground(_ ctx: CGContext) {
        ctx.setFillColor(NSColor(red: 9/255, green: 11/255, blue: 17/255, alpha: 1).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setStrokeColor(NSColor(red: 0.27, green: 0.86, blue: 1, alpha: 0.08).cgColor)
        ctx.setLineWidth(2)
        var x = -height
        while x < width {
            ctx.move(to: CGPoint(x: x, y: 0))
            ctx.addLine(to: CGPoint(x: x + height, y: height))
            x += 28
        }
        ctx.strokePath()
    }

    private static func drawHeader(song: Song, strum: StrumPattern) {
        ("GUITAR MATE  ·  4K STUDY CHART" as NSString)
            .draw(at: NSPoint(x: 120, y: 2040), withAttributes: attrs(36, weight: .semibold, color: cyan))
        (song.title as NSString)
            .draw(at: NSPoint(x: 120, y: 1940), withAttributes: attrs(84, weight: .bold, color: cream))
        let meta = "\(song.year)  ·  \(song.style)  ·  Key \(song.key)  ·  Capo \(song.capo)  ·  \(song.bpm) BPM  ·  \(song.timeSignature)  ·  \(strum.name)"
        (meta as NSString).draw(at: NSPoint(x: 120, y: 1880), withAttributes: attrs(32, weight: .medium, color: cyan))
        var x: CGFloat = 2680
        for name in song.chordNames.prefix(4) {
            drawChordBox(ChordLibrary.shape(named: name), in: CGRect(x: x, y: 1720, width: 260, height: 340), large: false)
            x += 280
        }
    }

    private static func drawSections(song: Song) {
        var y = 1680
        for section in song.sections {
            (section.name.uppercased() as NSString)
                .draw(at: NSPoint(x: 120, y: CGFloat(y)), withAttributes: attrs(30, weight: .bold, color: violet))
            y -= 50
            let chords = section.chords.map(\.name).joined(separator: "   ")
            (chords as NSString).draw(at: NSPoint(x: 120, y: CGFloat(y)), withAttributes: attrs(28, weight: .semibold, color: cyan))
            y -= 46
            for line in section.lyrics {
                (line.chordLine as NSString).draw(at: NSPoint(x: 120, y: CGFloat(y)), withAttributes: attrs(24, weight: .medium, color: cyan))
                y -= 34
                (line.lyric as NSString).draw(at: NSPoint(x: 120, y: CGFloat(y)), withAttributes: attrs(28, weight: .regular, color: cream))
                y -= 42
            }
            if !section.tab.isEmpty {
                for bar in section.tab.prefix(2) {
                    let tab = asciiTab(bar)
                    (tab as NSString).draw(in: NSRect(x: 120, y: CGFloat(y - 150), width: 2400, height: 160),
                                           withAttributes: [
                                            .font: NSFont.monospacedSystemFont(ofSize: 22, weight: .medium),
                                            .foregroundColor: cream
                                           ])
                    y -= 170
                }
            }
            y -= 24
            if y < 120 { break }
        }
        ("Original teaching chart  ·  Neeberman Digital  ·  www.neebermandigital.com" as NSString)
            .draw(at: NSPoint(x: 120, y: 60), withAttributes: attrs(22, weight: .regular, color: cream.withAlphaComponent(0.55)))
    }

    static func asciiTab(_ bar: TabBar) -> String {
        var columns: [[String]] = []
        for note in bar.notes {
            var column = Array(repeating: "-", count: 6)
            // Catalog TAB uses string 1 = high E through string 6 = low E.
            let idx = max(0, min(5, note.string - 1))
            column[idx] = String(note.fret)
            columns.append(column)
        }
        if columns.isEmpty { columns = [Array(repeating: "-", count: 6)] }
        let labels = ["e", "B", "G", "D", "A", "E"]
        return labels.enumerated().map { index, label in
            let body = columns.map { col in
                let cell = col[index]
                return cell.count == 1 ? "-\(cell)-" : cell
            }.joined()
            return "\(label)|\(body)|"
        }.joined(separator: "\n")
    }

    private static func drawChordBox(_ shape: ChordShape, in rect: CGRect, large: Bool) {
        let path = NSBezierPath(roundedRect: rect, xRadius: 18, yRadius: 18)
        NSColor(red: 25/255, green: 32/255, blue: 46/255, alpha: 1).setFill()
        path.fill()
        cyan.setStroke()
        path.lineWidth = 2
        path.stroke()
        (shape.name as NSString).draw(in: NSRect(x: rect.minX + 14, y: rect.maxY - (large ? 70 : 36), width: rect.width - 28, height: large ? 54 : 28),
                                      withAttributes: attrs(large ? 42 : 18, weight: .bold, color: cream))
        let left = rect.minX + (large ? 90 : 40)
        let top = rect.maxY - (large ? 150 : 78)
        let gapX = large ? 90.0 : 32.0
        let gapY = large ? 110.0 : 42.0
        let start = shape.diagramStartFret
        if start == 0 {
            cream.setFill()
            NSBezierPath(rect: CGRect(x: left, y: top, width: gapX * 5, height: large ? 10 : 4)).fill()
        } else {
            ("\(start)" as NSString).draw(
                at: NSPoint(x: rect.minX + 16, y: top - gapY * 0.7),
                withAttributes: attrs(large ? 28 : 14, weight: .semibold, color: cream)
            )
        }
        for f in 0...4 {
            let y = top - CGFloat(f) * gapY
            let line = NSBezierPath()
            line.move(to: NSPoint(x: left, y: y))
            line.line(to: NSPoint(x: left + gapX * 5, y: y))
            NSColor.white.withAlphaComponent(0.45).setStroke()
            line.lineWidth = start == 0 || f > 0 ? 2 : 3
            line.stroke()
        }
        for s in 0..<6 {
            let x = left + CGFloat(s) * gapX
            let line = NSBezierPath()
            line.move(to: NSPoint(x: x, y: top))
            line.line(to: NSPoint(x: x, y: top - gapY * 4))
            NSColor.white.withAlphaComponent(0.7).setStroke()
            line.lineWidth = 2
            line.stroke()
        }
        for (s, fret) in shape.frets.enumerated() {
            let x = left + CGFloat(s) * gapX
            if fret == nil {
                ("X" as NSString).draw(at: NSPoint(x: x - 8, y: top + 12), withAttributes: attrs(large ? 22 : 12, weight: .bold, color: pink))
            } else if fret == 0 {
                let oval = NSBezierPath(ovalIn: CGRect(x: x - 10, y: top + 14, width: 20, height: 20))
                lime.setStroke()
                oval.lineWidth = 2
                oval.stroke()
            } else if let fret {
                let position = start == 0 ? fret : fret - start + 1
                let y = top - (CGFloat(position) - 0.5) * gapY
                let oval = NSBezierPath(ovalIn: CGRect(x: x - (large ? 22 : 10), y: y - (large ? 22 : 10),
                                                       width: large ? 44 : 20, height: large ? 44 : 20))
                cyan.setFill()
                oval.fill()
            }
        }
    }

    private static func attrs(_ size: CGFloat, weight: NSFont.Weight, color: NSColor) -> [NSAttributedString.Key: Any] {
        [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
    }

    private static let cream = NSColor(red: 0.89, green: 0.94, blue: 1, alpha: 1)
    private static let cyan = NSColor(red: 0.27, green: 0.86, blue: 1, alpha: 1)
    private static let violet = NSColor(red: 0.64, green: 0.35, blue: 1, alpha: 1)
    private static let pink = NSColor(red: 0.99, green: 0.29, blue: 0.63, alpha: 1)
    private static let lime = NSColor(red: 0.66, green: 0.94, blue: 0.38, alpha: 1)
}

enum Artwork {
    static func image(_ name: String) -> NSImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Artwork") {
            return NSImage(contentsOf: url)
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        return nil
    }
}

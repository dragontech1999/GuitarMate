import AppKit
import Foundation
import PDFKit

@main
enum ImportSmoke {
    static func main() {
        let plain = """
        Title: Night Practice
        Artist: Studio File
        Key: G
        Capo: 2
        BPM: 84

        [Verse]
        G          Cadd9
        Open strings and a quiet room
        Em7        D
        Count the changes in the gloom

        [Intro]
        e|--3-------3---|
        B|-------0------|
        G|-----0--------|
        D|--------------|
        A|--------------|
        E|--3-----------|
        """
        let chart = TranscriptionImporter.parse(text: plain, fallbackTitle: "fallback", sourceName: "night.txt")
        precondition(chart.song.title == "Night Practice")
        precondition(chart.artist == "Studio File")
        precondition(chart.song.key == "G")
        precondition(chart.song.capo == 2)
        precondition(chart.song.bpm == 84)
        precondition(chart.song.sections.contains(where: { $0.name.lowercased().contains("verse") }))
        precondition(chart.song.chordNames.contains("G"))
        precondition(chart.song.chordNames.contains("Cadd9"))
        precondition(chart.song.sections.contains(where: { !$0.tab.isEmpty }))
        precondition(chart.song.sections.flatMap(\.tab).flatMap(\.notes).contains(where: { $0.string == 1 && $0.fret == 3 }))
        precondition(chart.song.sections.contains(where: { $0.lyrics.contains(where: { $0.chordLine.contains("Cadd9") && $0.lyric.contains("quiet room") }) }))
        let strumChart = """
        Title: Porch Pattern
        Key: G
        Capo: 2
        BPM: 90

        Strumming Pattern
        First verse (picked) 105 bpm
        D U D U D U D U
        1 & 2 & 3 & 4 &

        Rest of song (main pattern) 107 bpm
        D . D U D . D U D . D U D U D U
        1 & 2 & 3 & 4 & 5 & 6 & 7 & 8 &

        [Verse 1]
        G
        Quiet porch light

        [Verse 2]
        C
        Later on the lane
        """
        let strummed = TranscriptionImporter.parse(text: strumChart, fallbackTitle: "x", sourceName: "porch.txt")
        precondition(strummed.song.sections.contains(where: { $0.name.lowercased().contains("verse 1") && $0.picked == true }))
        precondition(strummed.song.strumPattern(forSection: 0).slots.map(\.stroke) == [.down, .up, .down, .up, .down, .up, .down, .up])
        let main = strummed.song.customStrum
        precondition(main?.bars == 2)
        precondition(main?.slots.count == 16)
        precondition(main?.slots.map(\.stroke) == [.down, .rest, .down, .up, .down, .rest, .down, .up, .down, .rest, .down, .up, .down, .up, .down, .up])
        precondition(strummed.song.capo == 2)
        precondition(strummed.song.sections.first(where: { $0.picked == true })?.tab.isEmpty == false)
        precondition(strummed.song.bpm == 107)

        let sample = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("guitarmate-import-smoke.txt")
        try! plain.write(to: sample, atomically: true, encoding: .utf8)
        let fromFile = try! TranscriptionImporter.importFile(at: sample)
        precondition(fromFile.song.title == "Night Practice")

        let chordpro = """
        {title: Capo Study}
        {artist: Desk}
        {key: E}
        {capo: 1}
        [Verse]
        [E]Late light [B]on the glass
        [C#m]Hold the shape [A]and let it pass
        """
        let pro = TranscriptionImporter.parse(text: chordpro, fallbackTitle: "x", sourceName: "study.cho")
        precondition(pro.song.title == "Capo Study")
        precondition(pro.song.capo == 1)
        precondition(pro.song.chordNames.contains("E"))
        precondition(pro.song.chordNames.contains("C#m"))
        precondition(pro.song.sections.first?.lyrics.contains(where: { $0.lyric.contains("Late light") }) == true)

        let pdfURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("guitarmate-import-smoke.pdf")
        writeChartPDF(plain, to: pdfURL)
        let fromPDF = try! TranscriptionImporter.importFile(at: pdfURL)
        precondition(fromPDF.song.title == "Night Practice")
        precondition(fromPDF.artist == "Studio File")
        precondition(fromPDF.song.capo == 2)
        precondition(fromPDF.song.bpm == 84)
        precondition(fromPDF.song.chordNames.contains("Cadd9"))
        precondition(fromPDF.song.sections.contains(where: { $0.lyrics.contains(where: { $0.lyric.contains("quiet room") }) }))
        precondition(fromPDF.song.sections.contains(where: { !$0.tab.isEmpty }))
        precondition(fromPDF.sourceName.hasSuffix(".pdf"))

        let scannedURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("guitarmate-import-scan.pdf")
        writeScannedPDF(plain, to: scannedURL)
        let fromScan = try! TranscriptionImporter.importFile(at: scannedURL)
        precondition(fromScan.song.title.localizedCaseInsensitiveContains("Night"))
        precondition(fromScan.song.chordNames.contains(where: { $0 == "G" || $0 == "Cadd9" || $0 == "Em7" }))
        precondition(fromScan.song.sections.flatMap(\.lyrics).contains(where: { $0.lyric.localizedCaseInsensitiveContains("quiet") }))

        print("import smoke ok  plain=\(chart.song.sections.count) cho=\(pro.song.chordNames) pdf=\(fromPDF.song.title) scan=\(fromScan.song.title)")
    }

    static func writeChartPDF(_ text: String, to url: URL) {
        var media = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let consumer = CGDataConsumer(url: url as CFURL),
              let context = CGContext(consumer: consumer, mediaBox: &media, nil) else {
            fatalError("Could not write PDF")
        }
        context.beginPDFPage(nil)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black
        ]
        var y: CGFloat = 740
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            (String(line) as NSString).draw(at: CGPoint(x: 48, y: y), withAttributes: attributes)
            y -= 18
        }
        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
        context.closePDF()
    }

    static func writeScannedPDF(_ text: String, to url: URL) {
        let size = NSSize(width: 1224, height: 1584)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()
        let font = NSFont.monospacedSystemFont(ofSize: 26, weight: .regular)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black
        ]
        var y: CGFloat = size.height - 80
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            (String(line) as NSString).draw(at: NSPoint(x: 72, y: y), withAttributes: attributes)
            y -= 36
        }
        image.unlockFocus()
        let document = PDFDocument()
        guard let page = PDFPage(image: image) else { fatalError("Could not make scanned page") }
        document.insert(page, at: 0)
        guard document.write(to: url) else { fatalError("Could not write scanned PDF") }
    }
}

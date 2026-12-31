import AppKit
import Foundation

@main
enum Smoke {
    static func main() {
        precondition(SongCatalog.all.count >= 16, "song library too small")
        precondition(Set(SongCatalog.all.map(\.year)).count >= 10, "need a decade of years")
        precondition(LessonCatalog.all.count >= 16, "curriculum too small")
        precondition(StrumCatalog.all.count >= 16, "strum library too small")
        precondition(SongCatalog.all.contains(where: { $0.year == 2026 }), "missing current-year study")
        precondition(SongCatalog.all.contains(where: { $0.year == 2016 }), "missing 2016 study")
        for song in SongCatalog.all {
            precondition(!song.sections.isEmpty, song.title)
            precondition(!song.chordNames.isEmpty, song.title)
            for name in song.chordNames {
                let shape = ChordLibrary.shape(named: name)
                precondition(shape.frets.count == 6, name)
            }
        }
        let song = SongCatalog.all[0]
        guard let data = ChartRenderer.render(song: song, strum: StrumCatalog.pattern(id: song.strumID)),
              let image = NSImage(data: data) else {
            fputs("4K chart render failed\n", stderr)
            exit(1)
        }
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else {
            fputs("chart bitmap missing\n", stderr)
            exit(1)
        }
        precondition(rep.pixelsWide == 3840 && rep.pixelsHigh == 2160, "chart is not 4K: \(rep.pixelsWide)x\(rep.pixelsHigh)")
        let out = URL(fileURLWithPath: "build/smoke-chart-4k.png")
        try? FileManager.default.createDirectory(at: URL(fileURLWithPath: "build"), withIntermediateDirectories: true)
        try! data.write(to: out)
        print("smoke ok  songs=\(SongCatalog.all.count) lessons=\(LessonCatalog.all.count) strums=\(StrumCatalog.all.count) chart=\(rep.pixelsWide)x\(rep.pixelsHigh)")
    }
}

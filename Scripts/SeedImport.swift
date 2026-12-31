import Foundation

@main
enum SeedImport {
    static func main() throws {
        let sample = URL(fileURLWithPath: CommandLine.arguments[1])
        let chart = try TranscriptionImporter.importFile(at: sample)
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = root.appendingPathComponent("GuitarMate")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("imported-charts.json")
        let data = try JSONEncoder().encode([chart])
        try data.write(to: url, options: .atomic)
        print("seeded \(chart.song.title) -> \(url.path)")
    }
}

import AppKit
import Foundation
import PDFKit
import Vision

struct ImportedChart: Identifiable, Codable, Hashable {
    var id: UUID
    var sourceName: String
    var artist: String
    var importedAt: Date
    var song: Song
}

enum TranscriptionImporter {
    static let allowedExtensions = ["txt", "cho", "chopro", "crd", "chordpro", "tab", "md", "onsong", "json", "text", "pdf"]

    static func canImport(_ url: URL) -> Bool {
        allowedExtensions.contains(url.pathExtension.lowercased())
    }

    static func importFile(at url: URL) throws -> ImportedChart {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let name = url.deletingPathExtension().lastPathComponent
        if url.pathExtension.lowercased() == "pdf" {
            let extracted = try extractPDF(at: url)
            var chart = parse(text: extracted.text, fallbackTitle: name, sourceName: url.lastPathComponent)
            let patterns = extracted.patterns.isEmpty ? StrumImport.patterns(in: extracted.text) : extracted.patterns
            StrumImport.apply(patterns, to: &chart.song)
            chart.song.blurb = ""
            chart.song.coach = ""
            return chart
        }
        let data = try Data(contentsOf: url)
        if url.pathExtension.lowercased() == "json", let chart = try? importJSON(data, sourceName: url.lastPathComponent) {
            return chart
        }
        guard let text = decode(data) else {
            throw ImportError.unreadable
        }
        var chart = parse(text: text, fallbackTitle: name, sourceName: url.lastPathComponent)
        StrumImport.apply(StrumImport.patterns(in: text), to: &chart.song)
        return chart
    }

    static func parse(text: String, fallbackTitle: String, sourceName: String) -> ImportedChart {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        if looksLikeChordPro(normalized) {
            return parseChordPro(normalized, fallbackTitle: fallbackTitle, sourceName: sourceName)
        }
        return parsePlainChart(normalized, fallbackTitle: fallbackTitle, sourceName: sourceName)
    }

    private static func importJSON(_ data: Data, sourceName: String) throws -> ImportedChart {
        if let chart = try? JSONDecoder().decode(ImportedChart.self, from: data) { return chart }
        if let song = try? JSONDecoder().decode(Song.self, from: data) {
            return ImportedChart(id: UUID(), sourceName: sourceName, artist: "", importedAt: Date(), song: prepared(song, sourceName: sourceName))
        }
        if let written = try? JSONDecoder().decode(WrittenSong.self, from: data) {
            return ImportedChart(id: UUID(), sourceName: sourceName, artist: "", importedAt: Date(), song: prepared(written.asSong(), sourceName: sourceName))
        }
        throw ImportError.unreadable
    }

    private static func parseChordPro(_ text: String, fallbackTitle: String, sourceName: String) -> ImportedChart {
        var title = fallbackTitle
        var artist = ""
        var key = "C"
        var capo = 0
        var bpm = 90
        var sectionName = "Chart"
        var sections: [SongSection] = []
        var lyrics: [LyricLine] = []
        var chords: [ChordHit] = []
        var tabLines: [String] = []

        func flushSection() {
            if !tabLines.isEmpty {
                let bars = parseTabBlock(tabLines)
                if sections.isEmpty && lyrics.isEmpty && chords.isEmpty {
                    sections.append(SongSection(name: sectionName, chords: chords, lyrics: lyrics, tab: bars))
                } else if var last = sections.last, last.name == sectionName {
                    last.tab.append(contentsOf: bars)
                    sections[sections.count - 1] = last
                } else {
                    sections.append(SongSection(name: sectionName, chords: uniqueHits(chords), lyrics: lyrics, tab: bars))
                }
                tabLines = []
                lyrics = []
                chords = []
                return
            }
            guard !lyrics.isEmpty || !chords.isEmpty else { return }
            sections.append(SongSection(name: sectionName, chords: uniqueHits(chords), lyrics: lyrics, tab: []))
            lyrics = []
            chords = []
        }

        for raw in text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("{") && line.hasSuffix("}") {
                let body = String(line.dropFirst().dropLast())
                let parts = body.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                let directive = parts.first?.lowercased() ?? ""
                let value = parts.count > 1 ? parts[1] : ""
                switch directive {
                case "title", "t": title = value.isEmpty ? title : value
                case "artist", "subtitle", "st": artist = value
                case "key": key = value.isEmpty ? key : value
                case "capo": capo = Int(value) ?? capo
                case "tempo", "bpm": bpm = Int(value.filter(\.isNumber)) ?? bpm
                case "start_of_chorus", "soc":
                    flushSection(); sectionName = "Chorus"
                case "end_of_chorus", "eoc":
                    flushSection(); sectionName = "Verse"
                case "start_of_verse", "sov":
                    flushSection(); sectionName = "Verse"
                case "comment", "c":
                    if !value.isEmpty { flushSection(); sectionName = value }
                default: break
                }
                continue
            }
            if isTabLine(line) {
                tabLines.append(raw)
                continue
            }
            if !tabLines.isEmpty { flushSection() }
            if line.isEmpty {
                if !lyrics.isEmpty { lyrics.append(LyricLine(chordLine: "", lyric: "")) }
                continue
            }
            let parsed = expandChordProLine(line)
            lyrics.append(parsed.line)
            chords.append(contentsOf: parsed.chords.map { ChordHit(name: $0, beats: 4) })
        }
        flushSection()
        var chart = makeChart(title: title, artist: artist, key: key, capo: capo, bpm: bpm, sections: sections, sourceName: sourceName, fallbackText: text)
        StrumImport.apply(StrumImport.patterns(in: text), to: &chart.song)
        return chart
    }

    private static func parsePlainChart(_ text: String, fallbackTitle: String, sourceName: String) -> ImportedChart {
        var title = fallbackTitle
        var artist = ""
        var key = "C"
        var capo = 0
        var bpm = 90
        var sectionName = "Chart"
        var sections: [SongSection] = []
        var lyrics: [LyricLine] = []
        var chords: [ChordHit] = []
        var tabLines: [String] = []
        var pendingChordLine = ""
        var sawContent = false

        func flushTab() {
            guard !tabLines.isEmpty else { return }
            let bars = parseTabBlock(tabLines)
            if let index = sections.lastIndex(where: { $0.name == sectionName }) {
                sections[index].tab.append(contentsOf: bars)
            } else {
                sections.append(SongSection(name: sectionName, chords: uniqueHits(chords), lyrics: lyrics, tab: bars))
                lyrics = []
                chords = []
            }
            tabLines = []
        }

        func flushSection() {
            flushTab()
            guard !lyrics.isEmpty || !chords.isEmpty else { return }
            if let index = sections.lastIndex(where: { $0.name == sectionName && $0.lyrics.isEmpty && $0.chords.isEmpty }) {
                sections[index].lyrics = lyrics
                sections[index].chords = uniqueHits(chords)
            } else {
                sections.append(SongSection(name: sectionName, chords: uniqueHits(chords), lyrics: lyrics, tab: []))
            }
            lyrics = []
            chords = []
        }

        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        for (index, raw) in lines.enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if let meta = metadata(from: line) {
                switch meta.0 {
                case "title": title = meta.1
                case "artist": artist = meta.1
                case "key": key = meta.1
                case "capo": capo = Int(meta.1.filter(\.isNumber)) ?? capo
                case "bpm", "tempo": bpm = Int(meta.1.filter(\.isNumber)) ?? bpm
                default: break
                }
                sawContent = true
                continue
            }
            if skipImportedLine(line) || StrumImport.isStrumNoise(line) {
                continue
            }
            if !isChordLine(line), StrumImport.looksLikeStrumDebris(line) {
                continue
            }
            if !sawContent, index < 3, artist.isEmpty, title == fallbackTitle, looksLikeTitleLine(line) {
                title = line
                sawContent = true
                continue
            }
            if isTabLine(raw) || isTabLine(line) {
                sawContent = true
                tabLines.append(raw)
                continue
            }
            if !tabLines.isEmpty { flushTab() }
            if let header = sectionHeader(line) {
                if !pendingChordLine.isEmpty {
                    lyrics.append(LyricLine(chordLine: pendingChordLine, lyric: ""))
                    pendingChordLine = ""
                }
                flushSection()
                sectionName = header
                sawContent = true
                continue
            }
            if line.isEmpty {
                if !pendingChordLine.isEmpty {
                    lyrics.append(LyricLine(chordLine: pendingChordLine, lyric: ""))
                    pendingChordLine = ""
                }
                continue
            }
            sawContent = true
            if let recovered = recoveredChordLine(line) {
                if !pendingChordLine.isEmpty {
                    lyrics.append(LyricLine(chordLine: pendingChordLine, lyric: ""))
                }
                pendingChordLine = recovered
                chords.append(contentsOf: chordTokens(in: recovered).map { ChordHit(name: $0, beats: 4) })
                continue
            }
            if isChordLine(line) {
                if !pendingChordLine.isEmpty {
                    lyrics.append(LyricLine(chordLine: pendingChordLine, lyric: ""))
                }
                pendingChordLine = line
                chords.append(contentsOf: chordTokens(in: line).map { ChordHit(name: $0, beats: 4) })
                continue
            }
            if line.contains("[") && line.contains("]") {
                let parsed = expandChordProLine(line)
                lyrics.append(parsed.line)
                chords.append(contentsOf: parsed.chords.map { ChordHit(name: $0, beats: 4) })
                pendingChordLine = ""
            } else {
                lyrics.append(LyricLine(chordLine: pendingChordLine, lyric: line))
                pendingChordLine = ""
                chords.append(contentsOf: chordTokens(in: line).map { ChordHit(name: $0, beats: 4) })
            }
        }
        if !pendingChordLine.isEmpty {
            lyrics.append(LyricLine(chordLine: pendingChordLine, lyric: ""))
            pendingChordLine = ""
        }
        flushSection()
        if artist.isEmpty, let split = splitTitleArtist(title) {
            title = split.0
            artist = split.1
        }
        if key == "C", let first = sections.flatMap(\.chords).first?.name {
            key = first
        }
        var chart = makeChart(title: title, artist: artist, key: key, capo: capo, bpm: bpm, sections: sections, sourceName: sourceName, fallbackText: text)
        StrumImport.apply(StrumImport.patterns(in: text), to: &chart.song)
        return chart
    }

    private static func makeChart(title: String, artist: String, key: String, capo: Int, bpm: Int,
                                  sections: [SongSection], sourceName: String, fallbackText: String) -> ImportedChart {
        var built = sections.filter { !$0.chords.isEmpty || !$0.lyrics.isEmpty || !$0.tab.isEmpty }
        if built.count > 1, built.first?.name == "Chart" {
            let opening = built[0]
            let useful = opening.lyrics.contains { line in
                !line.chordLine.trimmingCharacters(in: .whitespaces).isEmpty || line.lyric.count < 48
            }
            if !useful || opening.lyrics.allSatisfy({ $0.lyric.count > 40 || $0.lyric.count <= 8 }) {
                built.removeFirst()
            }
        }
        if built.isEmpty {
            built = [SongSection(name: "Chart", chords: [ChordHit(name: key, beats: 4)],
                                 lyrics: fallbackText.split(separator: "\n").map { LyricLine(chordLine: "", lyric: String($0)) },
                                 tab: [])]
        }
        for i in built.indices where built[i].chords.isEmpty {
            let fromLyrics = built[i].lyrics.flatMap { chordTokens(in: $0.chordLine) }
            built[i].chords = uniqueHits(fromLyrics.map { ChordHit(name: $0, beats: 4) })
            if built[i].chords.isEmpty {
                built[i].chords = [ChordHit(name: key.isEmpty ? "G" : key, beats: 4)]
            }
        }
        let song = Song(
            id: "import-\(UUID().uuidString)",
            title: title,
            year: Calendar.current.component(.year, from: Date()),
            style: artist.isEmpty ? "Imported" : artist,
            key: key,
            capo: capo,
            bpm: max(40, min(200, bpm)),
            timeSignature: "4/4",
            level: .intermediate,
            strumID: "folk-down-up",
            cover: "cover-current",
            blurb: "",
            coach: "",
            sections: built
        )
        return ImportedChart(id: UUID(), sourceName: sourceName, artist: artist, importedAt: Date(), song: song)
    }

    private static func prepared(_ song: Song, sourceName: String) -> Song {
        var copy = song
        if !copy.id.hasPrefix("import-") { copy.id = "import-\(UUID().uuidString)" }
        copy.blurb = ""
        copy.coach = ""
        return copy
    }

    private static func expandChordProLine(_ line: String) -> (line: LyricLine, chords: [String]) {
        var chords: [String] = []
        var chordLine = ""
        var lyric = ""
        var index = line.startIndex
        while index < line.endIndex {
            if line[index] == "[", let end = line[index...].firstIndex(of: "]") {
                let name = String(line[line.index(after: index)..<end]).trimmingCharacters(in: .whitespaces)
                if isChordToken(name) {
                    chords.append(name)
                    if chordLine.count < lyric.count {
                        chordLine += String(repeating: " ", count: lyric.count - chordLine.count)
                    }
                    chordLine += name + " "
                }
                index = line.index(after: end)
            } else {
                lyric.append(line[index])
                index = line.index(after: index)
            }
        }
        return (LyricLine(chordLine: chordLine.trimmingCharacters(in: .whitespaces), lyric: lyric), chords)
    }

    static func parseTabBlock(_ lines: [String]) -> [TabBar] {
        let staff = lines.filter { isTabLine($0) }
        guard staff.count >= 6 else { return [] }
        var bars: [TabBar] = []
        var offset = 0
        while offset + 5 < staff.count {
            let group = Array(staff[offset..<(offset + 6)])
            offset += 6
            let bodies = group.map { line -> String in
                if let pipe = line.firstIndex(of: "|") {
                    return String(line[line.index(after: pipe)...]).replacingOccurrences(of: "|", with: "")
                }
                return line
            }
            let width = bodies.map(\.count).max() ?? 0
            var notes: [TabNote] = []
            var column = 0
            while column < width {
                var advanced = 1
                for (stringIndex, body) in bodies.enumerated() {
                    guard column < body.count else { continue }
                    let ch = body[body.index(body.startIndex, offsetBy: column)]
                    if ch.isNumber {
                        var digits = String(ch)
                        var look = column + 1
                        while look < body.count {
                            let next = body[body.index(body.startIndex, offsetBy: look)]
                            if next.isNumber { digits.append(next); look += 1 } else { break }
                        }
                        if let fret = Int(digits) {
                            notes.append(TabNote(string: stringIndex + 1, fret: fret, eighths: 0.5))
                        }
                        advanced = max(advanced, digits.count)
                    }
                }
                column += advanced
            }
            bars.append(TabBar(label: "Tab \(bars.count + 1)", notes: notes))
        }
        return bars
    }

    static func isChordLine(_ line: String) -> Bool {
        let tokens = line.split(whereSeparator: { $0.isWhitespace || $0 == "|" || $0 == "-" }).map(String.init)
        guard !tokens.isEmpty else { return false }
        let chords = tokens.filter(isChordToken)
        return chords.count >= 1 && Double(chords.count) / Double(tokens.count) >= 0.6
    }

    static func chordTokens(in line: String) -> [String] {
        line.split(whereSeparator: { $0.isWhitespace || $0 == "|" }).map(String.init).filter(isChordToken)
    }

    static func isChordToken(_ token: String) -> Bool {
        let trimmed = token.trimmingCharacters(in: CharacterSet(charactersIn: "[](),."))
        guard let first = trimmed.first, "ABCDEFG".contains(first) else { return false }
        let pattern = #"^[A-G][#b]?(?:maj|min|m|dim|aug|sus|add|M)?[0-9]{0,2}(?:(?:sus|add|maj|m)[0-9]{0,2})?(?:/[A-G][#b]?)?$"#
        return trimmed.range(of: pattern, options: .regularExpression) != nil
    }

    private static func isTabLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let pattern = #"^[eEbBgGdDaA]\s*\|"#
        return trimmed.range(of: pattern, options: .regularExpression) != nil
    }

    private static func sectionHeader(_ line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: CharacterSet(charactersIn: "[]: "))
        let names = ["intro", "verse", "chorus", "bridge", "outro", "pre-chorus", "prechorus", "solo", "instrumental", "hook", "refrain", "interlude", "tab"]
        let lower = trimmed.lowercased()
        if names.contains(where: { lower == $0 || lower.hasPrefix($0 + " ") || lower.hasPrefix($0) && lower.count <= $0.count + 3 }) {
            return trimmed
        }
        if line.hasPrefix("[") && line.hasSuffix("]") { return String(line.dropFirst().dropLast()) }
        return nil
    }

    private static func metadata(from line: String) -> (String, String)? {
        let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 2 else { return nil }
        let key = parts[0].lowercased()
        guard ["title", "artist", "key", "capo", "bpm", "tempo"].contains(key) else { return nil }
        return (key, parts[1])
    }

    private static func skipImportedLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        if lower == "chords" || lower.hasPrefix("tuning:") || lower.hasPrefix("difficulty:") { return true }
        if lower.range(of: #"^page\s*\d+\s*/\s*\d+$"#, options: .regularExpression) != nil { return true }
        if trimmed.range(of: #"^[0-9xX\s.\-]+$"#, options: .regularExpression) != nil { return true }
        return false
    }

    private static func recoveredChordLine(_ line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let tokens = trimmed.split(whereSeparator: \.isWhitespace).map(String.init)
        if !tokens.isEmpty, tokens.count <= 8, trimmed.count <= 28 {
            let normalized = tokens.compactMap(normalizedChordToken)
            if normalized.count == tokens.count {
                return normalized.joined(separator: "  ")
            }
        }
        let compact = trimmed.replacingOccurrences(of: " ", with: "")
        guard compact.count >= 4 else { return nil }
        let allowed = CharacterSet(charactersIn: "I|l1ABCDEFGabcdefg#b/mMajsu0-9")
        guard compact.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        let spaced = compact
            .replacingOccurrences(of: "I", with: " ")
            .replacingOccurrences(of: "|", with: " ")
            .replacingOccurrences(of: "l", with: " ")
        let bars = spaced.split(whereSeparator: \.isWhitespace).map(String.init)
        let expanded = bars.map(expandBarToken)
        guard !expanded.isEmpty, expanded.allSatisfy({ !$0.isEmpty }) else { return nil }
        let chords = expanded.flatMap { $0 }
        guard chords.count >= 2 else { return nil }
        return chords.joined(separator: "  ")
    }

    private static func expandBarToken(_ token: String) -> [String] {
        if let chord = normalizedChordToken(token) { return [chord] }
        let letters = token.filter { "ABCDEFGabcdefg".contains($0) }
        guard letters.count == token.count, letters.count >= 2 else { return [] }
        return letters.compactMap { normalizedChordToken(String($0)) }
    }

    private static func normalizedChordToken(_ token: String) -> String? {
        let trimmed = token.trimmingCharacters(in: CharacterSet(charactersIn: "[](),.|"))
        if isChordToken(trimmed) { return trimmed }
        guard let first = trimmed.first, first.isLowercase, "abcdefg".contains(first) else { return nil }
        let raised = first.uppercased() + trimmed.dropFirst()
        return isChordToken(raised) ? raised : nil
    }

    private static func splitTitleArtist(_ title: String) -> (String, String)? {
        guard let range = title.range(of: " by ", options: [.caseInsensitive, .backwards]) else { return nil }
        let name = String(title[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
        let artist = String(title[range.upperBound...]).trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, !artist.isEmpty else { return nil }
        return (name, artist)
    }

    private static func looksLikeTitleLine(_ line: String) -> Bool {
        !line.isEmpty && !isChordLine(line) && !isTabLine(line) && sectionHeader(line) == nil && line.count < 80
    }

    private static func looksLikeChordPro(_ text: String) -> Bool {
        text.contains("{title") || text.contains("{t:") || (text.contains("[") && text.contains("]") && text.contains("{"))
    }

    private static func uniqueHits(_ hits: [ChordHit]) -> [ChordHit] {
        var result: [ChordHit] = []
        for hit in hits where result.last?.name != hit.name {
            result.append(hit)
        }
        return result.isEmpty ? hits : result
    }

    private static func decode(_ data: Data) -> String? {
        String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .utf16)
            ?? String(data: data, encoding: .isoLatin1)
    }

    private static func textFromPDF(at url: URL) throws -> String {
        try extractPDF(at: url).text
    }

    private static func extractPDF(at url: URL) throws -> (text: String, patterns: [ImportedStrum]) {
        guard let document = PDFDocument(url: url), document.pageCount > 0 else {
            throw ImportError.unreadable
        }
        var pages: [String] = []
        var patterns: [ImportedStrum] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            if let image = renderPage(page, scale: 3.2) ?? thumbnailImage(page) {
                patterns.append(contentsOf: StrumImport.patterns(on: image))
            }
            let extracted = cleanedPDFText(layoutText(from: page))
            if usableChartText(extracted) {
                pages.append(extracted)
                continue
            }
            if let recognized = recognizePage(page) {
                let cleaned = cleanedPDFText(recognized)
                if usableChartText(cleaned) {
                    pages.append(cleaned)
                }
            }
        }
        let joined = pages.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard usableChartText(joined) else { throw ImportError.emptyPDF }
        if patterns.isEmpty {
            patterns = StrumImport.patterns(in: joined)
        }
        return (joined, patterns)
    }

    private static func layoutText(from page: PDFPage) -> String {
        let bounds = page.bounds(for: .mediaBox)
        if let selection = page.selection(for: bounds) {
            let lines = selection.selectionsByLine().compactMap { line -> String? in
                let value = line.string?.replacingOccurrences(of: "\u{00a0}", with: " ")
                let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return trimmed.isEmpty ? nil : value
            }
            if !lines.isEmpty {
                return lines.joined(separator: "\n")
            }
        }
        return page.string ?? ""
    }

    private static func recognizePage(_ page: PDFPage) -> String? {
        guard let image = renderPage(page, scale: 3.2) ?? thumbnailImage(page) else { return nil }
        var pieces = recognizePieces(in: image, crop: CGRect(x: 0, y: 0, width: 1, height: 1))
        pieces.append(contentsOf: bandChordPieces(in: image))
        pieces = dedupe(pieces)
        guard !pieces.isEmpty else { return nil }

        let ordered = pieces.sorted { left, right in
            if abs(left.y - right.y) > 0.008 { return left.y > right.y }
            return left.x < right.x
        }
        var lines: [[OCRPiece]] = []
        for piece in ordered {
            if var last = lines.last, let anchor = last.first,
               abs(anchor.y - piece.y) <= max(0.007, min(anchor.height, piece.height) * 0.65) {
                last.append(piece)
                lines[lines.count - 1] = last
            } else {
                lines.append([piece])
            }
        }
        return lines.map(formatOCRLine).joined(separator: "\n")
    }

    private struct OCRPiece {
        var text: String
        var x: CGFloat
        var y: CGFloat
        var height: CGFloat
    }

    private static func renderPage(_ page: PDFPage, scale: CGFloat) -> CGImage? {
        let bounds = page.bounds(for: .mediaBox)
        let width = max(1, Int(bounds.width * scale))
        let height = max(1, Int(bounds.height * scale))
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.saveGState()
        context.scaleBy(x: scale, y: scale)
        page.draw(with: .mediaBox, to: context)
        context.restoreGState()
        return context.makeImage()
    }

    private static func thumbnailImage(_ page: PDFPage) -> CGImage? {
        let thumbnail = page.thumbnail(of: CGSize(width: 1800, height: 2400), for: .mediaBox)
        var rect = CGRect(origin: .zero, size: thumbnail.size)
        return thumbnail.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    private static func bandChordPieces(in image: CGImage) -> [OCRPiece] {
        let bands = 8
        let overlap = 0.04
        var found: [OCRPiece] = []
        for index in 0..<bands {
            let start = max(0, CGFloat(index) / CGFloat(bands) - overlap)
            let end = min(1, CGFloat(index + 1) / CGFloat(bands) + overlap)
            let crop = CGRect(x: 0, y: start, width: 1, height: end - start)
            for piece in recognizePieces(in: image, crop: crop) where isChordToken(piece.text) || isChordLine(piece.text) {
                found.append(piece)
            }
        }
        return found
    }

    private static func recognizePieces(in image: CGImage, crop: CGRect) -> [OCRPiece] {
        let pixelCrop = CGRect(
            x: crop.minX * CGFloat(image.width),
            y: crop.minY * CGFloat(image.height),
            width: crop.width * CGFloat(image.width),
            height: crop.height * CGFloat(image.height)
        ).integral
        guard let cropped = image.cropping(to: pixelCrop) else { return [] }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try? VNImageRequestHandler(cgImage: cropped, options: [:]).perform([request])
        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty else { return nil }
            let box = observation.boundingBox
            let x = crop.minX + box.minX * crop.width
            let yFromTop = crop.minY + (1 - box.midY) * crop.height
            return OCRPiece(text: text, x: x, y: 1 - yFromTop, height: box.height * crop.height)
        }
    }

    private static func dedupe(_ pieces: [OCRPiece]) -> [OCRPiece] {
        var kept: [OCRPiece] = []
        for piece in pieces.sorted(by: { $0.text.count > $1.text.count }) {
            let duplicate = kept.contains { existing in
                abs(existing.y - piece.y) < 0.012
                    && abs(existing.x - piece.x) < 0.04
                    && (existing.text == piece.text || existing.text.contains(piece.text) || piece.text.contains(existing.text))
            }
            if !duplicate { kept.append(piece) }
        }
        return kept
    }

    private static func formatOCRLine(_ line: [OCRPiece]) -> String {
        let ordered = line.sorted { $0.x < $1.x }
        let tokens = ordered.flatMap { piece -> [String] in
            let parts = piece.text.split(whereSeparator: \.isWhitespace).map(String.init)
            return parts.isEmpty ? [piece.text] : parts
        }
        if !tokens.isEmpty && tokens.allSatisfy(isChordToken) {
            var columns = Array(repeating: Character(" "), count: 72)
            for piece in ordered {
                let words = piece.text.split(whereSeparator: \.isWhitespace).map(String.init)
                var cursor = min(68, max(0, Int(piece.x * 72)))
                for word in words where isChordToken(word) {
                    for character in word {
                        if cursor < columns.count { columns[cursor] = character }
                        cursor += 1
                    }
                    cursor += 2
                }
            }
            return String(columns).replacingOccurrences(of: #"\s+$"#, with: "", options: .regularExpression)
        }
        return ordered.map(\.text).joined(separator: "  ")
    }

    private static func cleanedPDFText(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "\u{2011}", with: "-")
            .replacingOccurrences(of: "\u{2013}", with: "-")
            .replacingOccurrences(of: "\u{2014}", with: "-")
            .replacingOccurrences(of: "♯", with: "#")
            .replacingOccurrences(of: "♭", with: "b")
            .replacingOccurrences(of: "\u{000c}", with: "\n\n")
    }

    private static func usableChartText(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 8 else { return false }
        let letters = trimmed.filter(\.isLetter).count
        return letters >= 4
    }

    enum ImportError: LocalizedError {
        case unreadable
        case emptyPDF

        var errorDescription: String? {
            switch self {
            case .unreadable: "The file could not be read."
            case .emptyPDF: "The PDF has no readable chord, lyric, or tab text."
            }
        }
    }
}

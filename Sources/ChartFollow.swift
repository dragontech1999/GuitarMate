import Foundation

/// Ties playback to the chords printed above each lyric line.
enum ChartFollow {
    struct Token {
        var name: String
        var line: Int
        var range: Range<String.Index>
    }

    static func tokens(in line: String, lineIndex: Int = 0) -> [Token] {
        var words: [Range<String.Index>] = []
        var index = line.startIndex
        while index < line.endIndex {
            if isSeparator(line[index]) {
                index = line.index(after: index)
                continue
            }
            let start = index
            while index < line.endIndex, !isSeparator(line[index]) {
                index = line.index(after: index)
            }
            words.append(start..<index)
        }

        var found: [Token] = []
        var cursor = 0
        while cursor < words.count {
            var range = words[cursor]
            var text = String(line[range])
            if cursor + 1 < words.count {
                let next = String(line[words[cursor + 1]])
                if next.hasPrefix("("), next.hasSuffix(")"), chordName(text + next) != nil {
                    range = range.lowerBound..<words[cursor + 1].upperBound
                    text += next
                    cursor += 1
                }
            }
            if let name = chordName(text) {
                found.append(Token(name: name, line: lineIndex, range: range))
            }
            cursor += 1
        }
        return found
    }

    static func tokens(in section: SongSection) -> [Token] {
        section.lyrics.enumerated().flatMap { tokens(in: $0.element.chordLine, lineIndex: $0.offset) }
    }

    /// Makes the playback sequence match the chords shown on the chart lines.
    static func aligned(_ song: Song, followDisplayed: Bool) -> Song {
        var copy = song
        copy.sections = song.sections.map { section in
            let shown = tokens(in: section).map(\.name)
            guard !shown.isEmpty else { return section }
            let stored = section.chords.map(\.name)
            guard shown != stored else { return section }
            let repeats = !stored.isEmpty && shown.count > stored.count && shown.count % stored.count == 0
                && shown.enumerated().allSatisfy { $0.element == stored[$0.offset % stored.count] }
            guard followDisplayed || repeats else { return section }
            var next = section
            let beats = section.chords.first?.beats ?? 4
            next.chords = shown.enumerated().map { offset, name in
                let duration = section.chords.isEmpty ? beats : section.chords[offset % section.chords.count].beats
                return ChordHit(name: name, beats: duration)
            }
            if section.picked == true {
                next.tab = StrumImport.pickingTab(for: next, capo: song.capo)
            }
            return next
        }
        return copy
    }

    /// The displayed chord that belongs to a playback step.
    static func token(in section: SongSection, at step: Int) -> Token? {
        let shown = tokens(in: section)
        guard !shown.isEmpty, section.chords.indices.contains(step) else { return nil }
        if shown.count == section.chords.count { return shown[step] }
        var cursor = 0
        var match: Token?
        for index in 0...step {
            let name = section.chords[index].name
            if let hit = shown[cursor...].firstIndex(where: { $0.name == name }) {
                match = shown[hit]
                cursor = hit + 1
            } else if cursor < shown.count, index == step, match == nil {
                match = shown[cursor]
            }
        }
        return match
    }

    private static func isSeparator(_ character: Character) -> Bool {
        character.isWhitespace || character == "|"
    }

    private static func chordName(_ raw: String) -> String? {
        var text = raw
            .replacingOccurrences(of: "А", with: "A")
            .replacingOccurrences(of: "В", with: "B")
            .replacingOccurrences(of: "С", with: "C")
            .replacingOccurrences(of: "Е", with: "E")
        text = text.trimmingCharacters(in: CharacterSet(charactersIn: "[],."))
        if text.hasPrefix("("), text.hasSuffix(")") {
            text = String(text.dropFirst().dropLast())
        }
        guard let first = text.first, "ABCDEFG".contains(first) else { return nil }
        if TranscriptionImporter.isChordToken(text) { return text }
        let extended = #"^[A-G][#b]?(?:maj|min|m|dim|aug|sus|add|M)?[0-9]{0,2}(?:\((?:add|sus|maj|no)?[#b]?[0-9]{1,2}\)|[#b][0-9]{1,2}|/[0-9])(?:/[A-G][#b]?)?$"#
        return text.range(of: extended, options: .regularExpression) != nil ? text : nil
    }
}

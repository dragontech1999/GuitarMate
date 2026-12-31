import Foundation

enum ChordLibrary {
    static let shapes: [ChordShape] = [
        shape("C", [nil, 3, 2, 0, 1, 0], [0, 3, 2, 0, 1, 0]),
        shape("D", [nil, nil, 0, 2, 3, 2], [0, 0, 0, 1, 3, 2]),
        shape("E", [0, 2, 2, 1, 0, 0], [0, 2, 3, 1, 0, 0]),
        shape("G", [3, 2, 0, 0, 0, 3], [2, 1, 0, 0, 0, 3]),
        shape("A", [nil, 0, 2, 2, 2, 0], [0, 0, 1, 2, 3, 0]),
        shape("Am", [nil, 0, 2, 2, 1, 0], [0, 0, 2, 3, 1, 0]),
        shape("Em", [0, 2, 2, 0, 0, 0], [0, 2, 3, 0, 0, 0]),
        shape("Dm", [nil, nil, 0, 2, 3, 1], [0, 0, 0, 2, 3, 1]),
        shape("F", [1, 3, 3, 2, 1, 1], [1, 3, 4, 2, 1, 1], barre: 1),
        shape("Bm", [nil, 2, 4, 4, 3, 2], [0, 1, 3, 4, 2, 1], barre: 2),
        shape("B", [nil, 2, 4, 4, 4, 2], [0, 1, 2, 3, 4, 1], barre: 2),
        shape("Cadd9", [nil, 3, 2, 0, 3, 0], [0, 2, 1, 0, 3, 0]),
        shape("G/B", [nil, 2, 0, 0, 0, 3], [0, 1, 0, 0, 0, 3]),
        shape("Dsus2", [nil, nil, 0, 2, 3, 0], [0, 0, 0, 1, 2, 0]),
        shape("Dsus4", [nil, nil, 0, 2, 3, 3], [0, 0, 0, 1, 2, 3]),
        shape("Asus2", [nil, 0, 2, 2, 0, 0], [0, 0, 1, 2, 0, 0]),
        shape("Asus4", [nil, 0, 2, 2, 3, 0], [0, 0, 1, 2, 3, 0]),
        shape("Esus4", [0, 2, 2, 2, 0, 0], [0, 2, 3, 4, 0, 0]),
        shape("Em7", [0, 2, 0, 0, 0, 0], [0, 2, 0, 0, 0, 0]),
        shape("Am7", [nil, 0, 2, 0, 1, 0], [0, 0, 2, 0, 1, 0]),
        shape("Cmaj7", [nil, 3, 2, 0, 0, 0], [0, 3, 2, 0, 0, 0]),
        shape("D7", [nil, nil, 0, 2, 1, 2], [0, 0, 0, 2, 1, 3]),
        shape("G7", [3, 2, 0, 0, 0, 1], [3, 2, 0, 0, 0, 1]),
        shape("A7", [nil, 0, 2, 0, 2, 0], [0, 0, 2, 0, 3, 0]),
        shape("E7", [0, 2, 0, 1, 0, 0], [0, 2, 0, 1, 0, 0]),
        shape("C7", [nil, 3, 2, 3, 1, 0], [0, 3, 2, 4, 1, 0]),
        shape("Fmaj7", [nil, nil, 3, 2, 1, 0], [0, 0, 3, 2, 1, 0]),
        shape("Bb", [nil, 1, 3, 3, 3, 1], [0, 1, 2, 3, 4, 1], barre: 1),
        shape("F#m", [2, 4, 4, 2, 2, 2], [1, 3, 4, 1, 1, 1], barre: 2),
        shape("C#m", [nil, 4, 6, 6, 5, 4], [0, 1, 3, 4, 2, 1], barre: 4),
        shape("Gmaj7", [3, 2, 0, 0, 0, 2], [3, 2, 0, 0, 0, 1]),
        shape("A6", [nil, 0, 2, 2, 2, 2], [0, 0, 1, 1, 1, 1]),
        shape("E5", [0, 2, 2, nil, nil, nil], [0, 1, 2, 0, 0, 0]),
        shape("A5", [nil, 0, 2, 2, nil, nil], [0, 0, 1, 2, 0, 0]),
        shape("D5", [nil, nil, 0, 2, 3, nil], [0, 0, 0, 1, 2, 0]),
        shape("G5", [3, 5, 5, nil, nil, nil], [1, 3, 4, 0, 0, 0]),
        shape("B7", [nil, 2, 1, 2, 0, 2], [0, 2, 1, 3, 0, 4])
    ]

    static func shape(named name: String) -> ChordShape {
        if let match = shapes.first(where: { $0.name == name }) { return match }
        return fallback(name)
    }

    static func midiNotes(for name: String, capo: Int = 0) -> [Int] {
        voicedNotes(for: name, capo: capo).map(\.midi)
    }

    static func voicedNotes(for name: String, capo: Int = 0) -> [(string: Int, midi: Int)] {
        let open = [40, 45, 50, 55, 59, 64]
        let shape = shape(named: name)
        return zip(open, shape.frets).enumerated().compactMap { index, pair in
            guard let fret = pair.1 else { return nil }
            return (string: index, midi: pair.0 + fret + capo)
        }
    }

    static func transposed(_ song: Song, by semitones: Int) -> Song {
        guard semitones != 0 else { return song }
        var copy = song
        copy.key = transposeKey(song.key, by: semitones)
        copy.sections = song.sections.map { section in
            var next = section
            next.chords = section.chords.map { ChordHit(name: transposeChord($0.name, by: semitones), beats: $0.beats) }
            next.lyrics = section.lyrics.map { line in
                LyricLine(chordLine: transposeChordLine(line.chordLine, by: semitones), lyric: line.lyric)
            }
            if section.picked == true {
                next.tab = StrumImport.pickingTab(for: next, capo: song.capo)
            } else {
                next.tab = section.tab.map { bar in
                    var shifted = bar
                    shifted.notes = bar.notes.map { note in
                        var moved = note
                        moved.fret = min(24, max(0, note.fret + semitones))
                        return moved
                    }
                    return shifted
                }
            }
            return next
        }
        return copy
    }

    static func transposeChord(_ name: String, by semitones: Int) -> String {
        guard semitones != 0 else { return name }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard let parsed = splitNote(trimmed) else { return name }
        let preferFlats = semitones < 0 || parsed.root.contains("b")
        var result = spell(parsed.pitch + semitones, flats: preferFlats) + parsed.suffix
        if let slash = parsed.bass {
            result += "/" + spell(slash + semitones, flats: preferFlats)
        }
        return result
    }

    static func transposeKey(_ key: String, by semitones: Int) -> String {
        transposeChord(key, by: semitones)
    }

    static func transposeChordLine(_ line: String, by semitones: Int) -> String {
        guard semitones != 0, !line.isEmpty else { return line }
        var output = ""
        var index = line.startIndex
        while index < line.endIndex {
            if let token = chordToken(in: line, at: index) {
                output += transposeChord(token.text, by: semitones)
                index = token.end
            } else {
                output.append(line[index])
                index = line.index(after: index)
            }
        }
        return output
    }

    private static func splitNote(_ name: String) -> (root: String, pitch: Int, suffix: String, bass: Int?)? {
        guard let first = name.first, "ABCDEFG".contains(first) else { return nil }
        var root = String(first)
        var rest = name.dropFirst()
        if let accidental = rest.first, accidental == "#" || accidental == "b" {
            root.append(accidental)
            rest = rest.dropFirst()
        }
        guard let pitch = pitchClass(root) else { return nil }
        var suffix = String(rest)
        var bass: Int?
        if let slash = suffix.firstIndex(of: "/") {
            let bassToken = String(suffix[suffix.index(after: slash)...])
            bass = pitchClass(bassToken)
            suffix = String(suffix[..<slash])
        }
        return (root, pitch, suffix, bass)
    }

    private static func chordToken(in line: String, at index: String.Index) -> (text: String, end: String.Index)? {
        guard "ABCDEFG".contains(line[index]) else { return nil }
        if index > line.startIndex {
            let previous = line[line.index(before: index)]
            if previous.isLetter || previous.isNumber { return nil }
        }
        var end = line.index(after: index)
        if end < line.endIndex, line[end] == "#" || line[end] == "b" {
            end = line.index(after: end)
        }
        while end < line.endIndex {
            let character = line[end]
            if character.isLetter || character.isNumber || character == "(" || character == ")" || character == "+" {
                end = line.index(after: end)
            } else {
                break
            }
        }
        if end < line.endIndex, line[end] == "/" {
            var bassEnd = line.index(after: end)
            if bassEnd < line.endIndex, "ABCDEFG".contains(line[bassEnd]) {
                bassEnd = line.index(after: bassEnd)
                if bassEnd < line.endIndex, line[bassEnd] == "#" || line[bassEnd] == "b" {
                    bassEnd = line.index(after: bassEnd)
                }
                end = bassEnd
            }
        }
        let text = String(line[index..<end])
        guard let parsed = splitNote(text), isChordSuffix(parsed.suffix) else { return nil }
        if end < line.endIndex, line[end].isLetter { return nil }
        return (text, end)
    }

    private static func isChordSuffix(_ suffix: String) -> Bool {
        guard let first = suffix.first else { return true }
        return "mMsSaAdD0123456789(+#b".contains(first)
    }

    private static func pitchClass(_ token: String) -> Int? {
        let table = ["C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
                     "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11]
        return table[token]
    }

    private static func spell(_ pitch: Int, flats: Bool) -> String {
        let normalized = ((pitch % 12) + 12) % 12
        let sharps = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        let flatNames = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]
        return flats ? flatNames[normalized] : sharps[normalized]
    }

    private static func shape(_ name: String, _ frets: [Int?], _ fingers: [Int], barre: Int? = nil) -> ChordShape {
        ChordShape(name: name, frets: frets, fingers: fingers, barreFret: barre)
    }

    private static func fallback(_ name: String) -> ChordShape {
        // Movable E-shape major / minor guess so unknown songwriting chords still diagram.
        let roots = ["C": 8, "C#": 9, "Db": 9, "D": 10, "Eb": 11, "E": 0, "F": 1, "F#": 2, "Gb": 2,
                     "G": 3, "Ab": 4, "A": 5, "Bb": 6, "B": 7]
        let minor = name.contains("m") && !name.contains("maj")
        let parsed = splitNote(name)
        let fret: Int
        if let parsed {
            fret = (parsed.pitch - 4 + 12) % 12
        } else {
            let rootToken = name.replacingOccurrences(of: "maj7", with: "")
                .replacingOccurrences(of: "m7", with: "")
                .replacingOccurrences(of: "sus2", with: "")
                .replacingOccurrences(of: "sus4", with: "")
                .replacingOccurrences(of: "add9", with: "")
                .replacingOccurrences(of: "7", with: "")
                .replacingOccurrences(of: "m", with: "")
            fret = roots[rootToken] ?? 0
        }
        if minor {
            return ChordShape(name: name, frets: [fret, fret + 2, fret + 2, fret, fret, fret],
                              fingers: [1, 3, 4, 1, 1, 1], barreFret: fret == 0 ? nil : fret)
        }
        return ChordShape(name: name, frets: [fret, fret + 2, fret + 2, fret + 1, fret, fret],
                          fingers: [1, 3, 4, 2, 1, 1], barreFret: fret == 0 ? nil : fret)
    }
}

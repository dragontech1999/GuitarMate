import Foundation

enum Workspace: String, CaseIterable, Identifiable {
    case library, lessons, chords, strum, write, practice
    var id: String { rawValue }

    var title: String {
        switch self {
        case .library: "Songs"
        case .lessons: "Lessons"
        case .chords: "Chords"
        case .strum: "Strum"
        case .write: "Write"
        case .practice: "Practice"
        }
    }

    var icon: String {
        switch self {
        case .library: "music.note.list"
        case .lessons: "book.closed"
        case .chords: "square.grid.3x3"
        case .strum: "metronome"
        case .write: "pencil.and.outline"
        case .practice: "waveform"
        }
    }
}

enum SkillLevel: String, Codable, CaseIterable, Identifiable {
    case beginner, intermediate, advanced
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

enum StrumStroke: String, Codable {
    case down, up, mute, rest, bass
}

struct ChordShape: Hashable, Codable, Identifiable {
    var id: String { name }
    var name: String
    /// Low E to high E. `nil` is muted, `0` is open.
    var frets: [Int?]
    var fingers: [Int]
    var barreFret: Int?

    var tabLine: String {
        let parts = frets.map { fret -> String in
            guard let fret else { return "x" }
            return String(fret)
        }
        if parts.contains(where: { $0.count > 1 }) {
            return parts.joined(separator: " ")
        }
        return parts.joined()
    }

    /// First fret shown on a four-fret diagram. `0` keeps the nut.
    var diagramStartFret: Int {
        let fretted = frets.compactMap { $0 }.filter { $0 > 0 }
        guard let lowest = fretted.min(), let highest = fretted.max() else { return 0 }
        return highest <= 4 ? 0 : lowest
    }
}

struct StrumSlot: Hashable, Codable, Identifiable {
    var id: String { count + stroke.rawValue + String(accent) }
    var count: String
    var stroke: StrumStroke
    var accent: Bool
}

struct StrumPattern: Identifiable, Hashable, Codable {
    var id: String
    var name: String
    var family: String
    var timeSignature: String
    var suggestedBPM: Int
    var level: SkillLevel
    var summary: String
    var coach: String
    var slots: [StrumSlot]
    /// How many bars the slot list covers. Imported charts can print a two-bar pattern.
    var bars: Int? = nil

    var barCount: Int { max(1, bars ?? 1) }
    var slotsPerBar: Int { max(1, slots.count / barCount) }
}

struct TabNote: Hashable, Codable {
    var string: Int
    var fret: Int
    var eighths: Double
}

struct TabBar: Hashable, Codable, Identifiable {
    var id: String { label }
    var label: String
    var notes: [TabNote]
}

struct ChordHit: Hashable, Codable {
    var name: String
    var beats: Double
}

struct LyricLine: Hashable, Codable, Identifiable {
    var id: String { chordLine + lyric }
    var chordLine: String
    var lyric: String
}

struct SongSection: Hashable, Codable, Identifiable {
    var id: String { name }
    var name: String
    var chords: [ChordHit]
    var lyrics: [LyricLine]
    var tab: [TabBar]
    var picked: Bool? = nil
    var strumSlots: [StrumSlot]? = nil
    var strumBars: Int? = nil
    var sectionBPM: Int? = nil
}

struct Song: Identifiable, Hashable, Codable {
    var id: String
    var title: String
    var year: Int
    var style: String
    var key: String
    var capo: Int
    var bpm: Int
    var timeSignature: String
    var level: SkillLevel
    var strumID: String
    var cover: String
    var blurb: String
    var coach: String
    var sections: [SongSection]
    var customStrum: StrumPattern? = nil

    func strumPattern(forSection index: Int) -> StrumPattern {
        if sections.indices.contains(index), let slots = sections[index].strumSlots, !slots.isEmpty {
            let bars = max(1, sections[index].strumBars ?? 1)
            return StrumPattern(
                id: "section-\(index)",
                name: sections[index].picked == true ? "\(sections[index].name) picked" : sections[index].name,
                family: "Imported",
                timeSignature: timeSignature,
                suggestedBPM: sections[index].sectionBPM ?? bpm,
                level: level,
                summary: "",
                coach: "",
                slots: slots,
                bars: bars
            )
        }
        if let customStrum { return customStrum }
        return StrumCatalog.pattern(id: strumID)
    }

    func isPicked(section index: Int) -> Bool {
        sections.indices.contains(index) && sections[index].picked == true
    }

    var chordNames: [String] {
        var seen: [String] = []
        for section in sections {
            for hit in section.chords where !seen.contains(hit.name) {
                seen.append(hit.name)
            }
        }
        return seen
    }
}

struct Lesson: Identifiable, Hashable {
    var id: String
    var number: Int
    var title: String
    var level: SkillLevel
    var minutes: Int
    var plate: String
    var goal: String
    var steps: [String]
    var drill: String
    var relatedSongIDs: [String]
    var relatedStrumID: String?
}

struct WrittenSong: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var key: String
    var capo: Int
    var bpm: Int
    var style: String
    var strumID: String
    var sections: [SongSection]
    var updated: Date

    init(title: String = "Untitled study",
         key: String = "G",
         capo: Int = 0,
         bpm: Int = 92,
         style: String = "Acoustic pop",
         strumID: String = "folk-down-up",
         sections: [SongSection] = WrittenSong.blankSections()) {
        self.id = UUID()
        self.title = title
        self.key = key
        self.capo = capo
        self.bpm = bpm
        self.style = style
        self.strumID = strumID
        self.sections = sections
        self.updated = Date()
    }

    static func blankSections() -> [SongSection] {
        ["Intro", "Verse", "Chorus", "Bridge", "Outro"].map { name in
            SongSection(
                name: name,
                chords: [ChordHit(name: "G", beats: 4), ChordHit(name: "D", beats: 4),
                         ChordHit(name: "Em", beats: 4), ChordHit(name: "C", beats: 4)],
                lyrics: [LyricLine(chordLine: "G          D          Em         C", lyric: "")],
                tab: []
            )
        }
    }

    func asSong() -> Song {
        Song(
            id: id.uuidString,
            title: title,
            year: Calendar.current.component(.year, from: Date()),
            style: style,
            key: key,
            capo: capo,
            bpm: bpm,
            timeSignature: "4/4",
            level: .intermediate,
            strumID: strumID,
            cover: "cover-current",
            blurb: "",
            coach: "",
            sections: sections
        )
    }
}

import Foundation

enum StrumCatalog {
    static let all: [StrumPattern] = [
        pattern("four-downs", "Four Downs", "Foundation", "4/4", 72, .beginner,
                "Four even downstrokes. The pulse every later pattern hangs on.",
                "Keep the wrist loose. Land each down on the beat, not ahead of it. Count out loud.",
                downs(["1", "2", "3", "4"], accents: [true, false, true, false])),
        pattern("down-up-8", "Down-Up Eighths", "Foundation", "4/4", 80, .beginner,
                "Continuous eighth notes: down on the beat, up on the and.",
                "The hand never stops. Missed strings on the upstroke still count as motion.",
                eighths("DUDUDUDU", accents: [0, 2, 4, 6])),
        pattern("old-faithful", "Old Faithful", "Folk", "4/4", 84, .beginner,
                "D · D U · U D U — the missing-strum method that unlocks most campfire songs.",
                "Keep the unused downs and ups moving in the air. The gap is part of the groove.",
                slots([("1", .down, true), ("&", .rest, false), ("2", .down, false), ("&", .up, false),
                       ("3", .rest, false), ("&", .up, false), ("4", .down, true), ("&", .up, false)])),
        pattern("island", "Island Strum", "Pop", "4/4", 92, .intermediate,
                "D · DU · UDU. The modern acoustic-pop engine of the last decade.",
                "Accent beat 1. The 4& upstroke should feel light and slightly early in the pocket.",
                slots([("1", .down, true), ("&", .rest, false), ("2", .down, false), ("&", .up, false),
                       ("3", .rest, false), ("&", .up, false), ("4", .down, false), ("&", .up, true)])),
        pattern("folk-down-up", "Folk Down-Up", "Folk", "4/4", 88, .beginner,
                "D · DU · D · DU. Two-bar folk songs sit here for years.",
                "Match the lyric consonants to the downs. Soften beats 2 and 4 if the vocal needs air.",
                slots([("1", .down, true), ("&", .rest, false), ("2", .down, false), ("&", .up, false),
                       ("3", .down, true), ("&", .rest, false), ("4", .down, false), ("&", .up, false)])),
        pattern("pop-16", "Pop Sixteenths", "Pop", "4/4", 100, .advanced,
                "Sixteenth-note down-up with ghosted inner strokes.",
                "Keep volume down. The groove lives in the ghosts, not in digging in.",
                sixteenths()),
        pattern("boom-chuck", "Boom-Chuck", "Country", "4/4", 108, .intermediate,
                "Bass note on the beat, chord on the offbeat. Country and modern radio guitar.",
                "Thumb finds the root. Fingers answer with a short, dry chuck. Do not blur the two.",
                slots([("1", .bass, true), ("&", .mute, false), ("2", .down, false), ("&", .mute, false),
                       ("3", .bass, true), ("&", .mute, false), ("4", .down, false), ("&", .mute, false)])),
        pattern("ballad", "Ballad Half-Time", "Ballad", "4/4", 68, .beginner,
                "Slow downs with a late upstroke. Leaves room for a singer.",
                "Let chords ring. Change on beat 1 of the next bar, not in the leftover sustain.",
                slots([("1", .down, true), ("&", .rest, false), ("2", .rest, false), ("&", .up, false),
                       ("3", .down, false), ("&", .rest, false), ("4", .rest, false), ("&", .up, false)])),
        pattern("six-eight", "6/8 Sway", "Ballad", "6/8", 56, .intermediate,
                "Two dotted-quarter pulses. Folk ballads and cinematic acoustic writing.",
                "Count 1-2-3, 4-5-6. Down on 1 and 4, lighter ups inside the sway.",
                slots([("1", .down, true), ("2", .up, false), ("3", .up, false),
                       ("4", .down, true), ("5", .up, false), ("6", .up, false)])),
        pattern("funk-chuck", "Muted Chuck", "Indie", "4/4", 104, .advanced,
                "Percussive sixteenths with left-hand muting.",
                "Release fretting pressure without leaving the strings. The chuck is the instrument.",
                slots([("1", .mute, true), ("e", .rest, false), ("&", .mute, false), ("a", .up, false),
                       ("2", .mute, true), ("e", .rest, false), ("&", .mute, false), ("a", .up, false),
                       ("3", .mute, true), ("e", .rest, false), ("&", .mute, false), ("a", .up, false),
                       ("4", .mute, true), ("e", .rest, false), ("&", .mute, false), ("a", .up, true)])),
        pattern("reggae", "Offbeat Skank", "Pop", "4/4", 78, .intermediate,
                "Ups on the ands only. Space is the point.",
                "Fret, upstroke, release. Never strum the downbeat.",
                slots([("1", .rest, false), ("&", .up, true), ("2", .rest, false), ("&", .up, true),
                       ("3", .rest, false), ("&", .up, true), ("4", .rest, false), ("&", .up, true)])),
        pattern("shuffle", "Shuffle Strum", "Blues", "12/8", 66, .intermediate,
                "Long-short pairs. Blues and southern rock pocket.",
                "Think triplets: down on 1, up on the last partial. Do not flatten it into eighths.",
                slots([("1", .down, true), ("trip", .rest, false), ("let", .up, false),
                       ("2", .down, false), ("trip", .rest, false), ("let", .up, false),
                       ("3", .down, true), ("trip", .rest, false), ("let", .up, false),
                       ("4", .down, false), ("trip", .rest, false), ("let", .up, false)])),
        pattern("indie-gallop", "Indie Gallop", "Indie", "4/4", 118, .advanced,
                "Long-short-short drive used in 2020s indie and alt radio.",
                "Keep the gallop in the right hand even when the left hand changes late.",
                slots([("1", .down, true), ("&", .down, false), ("a", .up, false),
                       ("2", .down, false), ("&", .down, false), ("a", .up, false),
                       ("3", .down, true), ("&", .down, false), ("a", .up, false),
                       ("4", .down, false), ("&", .down, false), ("a", .up, false)])),
        pattern("campfire", "Campfire", "Folk", "4/4", 96, .beginner,
                "D D U D U. First full pattern after four downs.",
                "The two ups should be lighter than the downs. Smile the groove, don't force it.",
                slots([("1", .down, true), ("&", .rest, false), ("2", .down, false), ("&", .up, false),
                       ("3", .down, true), ("&", .rest, false), ("4", .down, false), ("&", .up, false)])),
        pattern("calypso", "Calypso", "Pop", "4/4", 110, .intermediate,
                "Syncopated island cousin: D · x U D U.",
                "The rest on 2 is a lift. Stay relaxed through the skip.",
                slots([("1", .down, true), ("&", .rest, false), ("2", .mute, false), ("&", .up, false),
                       ("3", .down, true), ("&", .rest, false), ("4", .down, false), ("&", .up, false)])),
        pattern("punk-8", "Driving Eighths", "Indie", "4/4", 148, .intermediate,
                "All downstrokes in eighths. Punk, garage, and some modern choruses.",
                "Small motion. Economy beats violence. Keep the guitar from bouncing.",
                eighths("DDDDDDDD", accents: [0, 4])),
        pattern("travis-pulse", "Travis Pulse", "Folk", "4/4", 76, .advanced,
                "Alternating bass with treble answers. Fingerstyle doorway.",
                "Thumb keeps quarters. Index and middle pick 2 and 1 on the ands.",
                slots([("1", .bass, true), ("&", .up, false), ("2", .bass, false), ("&", .up, false),
                       ("3", .bass, true), ("&", .up, false), ("4", .bass, false), ("&", .up, false)])),
        pattern("worship-swell", "Swell Strum", "Ballad", "4/4", 72, .beginner,
                "Wide downs that grow through the bar. Anthemic acoustic writing.",
                "Start quieter than you think. Open the hand on beat 3 so the chorus can bloom.",
                slots([("1", .down, false), ("&", .rest, false), ("2", .down, false), ("&", .up, false),
                       ("3", .down, true), ("&", .rest, false), ("4", .down, true), ("&", .up, false)]))
    ]

    static func pattern(id: String) -> StrumPattern {
        all.first(where: { $0.id == id }) ?? all[0]
    }

    private static func pattern(_ id: String, _ name: String, _ family: String, _ meter: String,
                                _ bpm: Int, _ level: SkillLevel, _ summary: String, _ coach: String,
                                _ slots: [StrumSlot]) -> StrumPattern {
        StrumPattern(id: id, name: name, family: family, timeSignature: meter, suggestedBPM: bpm,
                     level: level, summary: summary, coach: coach, slots: slots, bars: 1)
    }

    private static func slots(_ items: [(String, StrumStroke, Bool)]) -> [StrumSlot] {
        items.map { StrumSlot(count: $0.0, stroke: $0.1, accent: $0.2) }
    }

    private static func downs(_ counts: [String], accents: [Bool]) -> [StrumSlot] {
        zip(counts, accents).map { StrumSlot(count: $0.0, stroke: .down, accent: $0.1) }
    }

    private static func eighths(_ code: String, accents: [Int]) -> [StrumSlot] {
        let counts = ["1", "&", "2", "&", "3", "&", "4", "&"]
        return code.enumerated().map { index, char in
            let stroke: StrumStroke = char == "D" ? .down : .up
            return StrumSlot(count: counts[index], stroke: stroke, accent: accents.contains(index))
        }
    }

    private static func sixteenths() -> [StrumSlot] {
        let counts = ["1", "e", "&", "a", "2", "e", "&", "a", "3", "e", "&", "a", "4", "e", "&", "a"]
        return counts.enumerated().map { index, count in
            let stroke: StrumStroke = index % 2 == 0 ? .down : .up
            let ghost = index % 4 != 0
            return StrumSlot(count: count, stroke: ghost && index % 2 == 1 ? .mute : stroke, accent: index % 4 == 0)
        }
    }
}

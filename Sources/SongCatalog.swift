import Foundation

enum SongCatalog {
    static let all: [Song] = [
        song("harbour-light", "Harbour Light", 2016, "Indie folk", "G", 0, 76, "4/4", .beginner, "folk-down-up", "cover-folk",
             "A 2016 kitchen-window folk study: ringing G shapes, Cadd9 colour, and a patient down-up.",
             "Let the open strings of G and Cadd9 ring into each other. Change on beat 1, never in the leftover sustain.",
             [
                section("Intro", chords: hits("G", "Cadd9", "Em7", "D"), lyrics: [], tab: [
                    bar("G colour", [(6, 3, 1), (3, 0, 0.5), (2, 0, 0.5), (1, 3, 1), (2, 0, 0.5), (3, 0, 0.5)]),
                    bar("Cadd9", [(5, 3, 1), (3, 0, 0.5), (2, 3, 0.5), (1, 0, 1), (2, 3, 0.5), (3, 0, 0.5)])
                ]),
                section("Verse", chords: hits("G", "Cadd9", "Em7", "D", "G", "Cadd9", "Em7", "D"), lyrics: [
                    line("G              Cadd9", "Harbour light on the kitchen pane"),
                    line("Em7            D", "I kept your jumper through the rain"),
                    line("G              Cadd9", "Radio low and the kettle on"),
                    line("Em7            D", "Counting boats until the dawn")
                ]),
                section("Chorus", chords: hits("Cadd9", "G", "D", "Em7", "Cadd9", "G", "D", "G"), lyrics: [
                    line("Cadd9          G", "Stay where the harbour holds the light"),
                    line("D              Em7", "I will learn the chords in time"),
                    line("Cadd9          G", "Every open string a vow"),
                    line("D              G", "I am playing softer now")
                ])
             ]),
        song("paper-city", "Paper City", 2017, "Acoustic pop", "C", 0, 96, "4/4", .beginner, "island", "cover-pop",
             "The four-chord acoustic-pop loop that defined late-2010s radio, written here as an original study.",
             "Island strum. Keep the 4& upstroke light so the vocal can sit on top.",
             [
                section("Verse", chords: hits("C", "G", "Am", "F", "C", "G", "Am", "F"), lyrics: [
                    line("C              G", "Paper city after rain"),
                    line("Am             F", "Every window spelling names"),
                    line("C              G", "I still walk the longer way"),
                    line("Am             F", "Just to hear the crossing say")
                ]),
                section("Chorus", chords: hits("F", "C", "G", "Am", "F", "C", "G", "C"), lyrics: [
                    line("F              C", "Hold the night a little longer"),
                    line("G              Am", "We were loud and we were younger"),
                    line("F              C", "Now the chorus is a hallway"),
                    line("G              C", "And I still know every doorway")
                ])
             ]),
        song("two-lane-radio", "Two-Lane Radio", 2018, "Modern country", "G", 0, 108, "4/4", .intermediate, "boom-chuck", "cover-country",
             "Boom-chuck country-pop: bass then chord, storytelling lines, G-family changes.",
             "Thumb on the root, fingers on the chuck. Keep the snare-like mute short.",
             [
                section("Verse", chords: hits("G", "D", "Em", "C", "G", "D", "C", "G"), lyrics: [
                    line("G              D", "Two-lane radio and a paper map"),
                    line("Em             C", "Dust on the dash and a borrowed cap"),
                    line("G              D", "You sang harmony on the county line"),
                    line("C              G", "I kept time with a nervous right hand")
                ]),
                section("Chorus", chords: hits("C", "G", "D", "Em", "C", "G", "D", "G"), lyrics: [
                    line("C              G", "Turn it up where the signal fades"),
                    line("D              Em", "We were gold in the passing lane"),
                    line("C              G", "Every chorus had a dirt-road twin"),
                    line("D              G", "Play it once and let it spin")
                ])
             ]),
        song("static-stairwell", "Static Stairwell", 2019, "Bedroom indie", "E", 0, 102, "4/4", .intermediate, "funk-chuck", "cover-indie",
             "Muted bedroom-indie groove. Space, chucks, and a small melodic hook in TAB.",
             "Fret lightly, then release. The riff is the identity; chords only bloom in the chorus.",
             [
                section("Intro", chords: hits("Em", "C", "G", "D"), lyrics: [], tab: [
                    bar("hook", [(6, 0, 0.5), (6, 0, 0.5), (5, 2, 0.5), (4, 2, 0.5), (3, 0, 0.5), (3, 0, 0.5), (2, 0, 0.5), (1, 0, 0.5)]),
                    bar("answer", [(6, 0, 0.5), (5, 3, 0.5), (4, 2, 0.5), (3, 0, 0.5), (2, 1, 1), (1, 0, 1)])
                ]),
                section("Verse", chords: hits("Em", "C", "G", "D", "Em", "C", "G", "D"), lyrics: [
                    line("Em             C", "Static in the stairwell light"),
                    line("G              D", "Somebody laughing out of sight"),
                    line("Em             C", "I learned the riff on a cheap guitar"),
                    line("G              D", "Muted strings and a cracked door")
                ]),
                section("Chorus", chords: hits("C", "G", "D", "Em", "C", "G", "D", "Em"), lyrics: [
                    line("C              G", "Leave the amp a little dirty"),
                    line("D              Em", "We were never trying to be pretty"),
                    line("C              G", "Just a pocket and a borrowed line"),
                    line("D              Em", "Play it quiet, keep it mine")
                ])
             ]),
        song("kitchen-window", "Kitchen Window", 2020, "Ballad", "D", 0, 68, "4/4", .beginner, "ballad", "cover-folk",
             "A 2020 isolation ballad. Slow changes, ringing D shapes, and honest dynamics.",
             "Half-time strum. Let D and A ring. Arrive at Bm with a clean barre or the easy xx4432 voicing if needed.",
             [
                section("Verse", chords: hits("D", "A", "Bm", "G", "D", "A", "G", "D"), lyrics: [
                    line("D              A", "Kitchen window, 4 a.m."),
                    line("Bm             G", "Streetlight writing on the stem"),
                    line("D              A", "I practised quietly so the house could sleep"),
                    line("G              D", "Every slow change a promise to keep")
                ]),
                section("Chorus", chords: hits("G", "D", "A", "Bm", "G", "D", "A", "D"), lyrics: [
                    line("G              D", "If the year is a held note"),
                    line("A              Bm", "Let it ring and do not rush"),
                    line("G              D", "I will meet you in the chorus"),
                    line("A              D", "When the quiet learns to trust")
                ])
             ]),
        song("overpass-neon", "Overpass Neon", 2021, "Festival indie", "A", 0, 118, "4/4", .intermediate, "indie-gallop", "cover-indie",
             "Driving 2021 indie: gallop strum, A-family chords, gang-vocal chorus.",
             "Right hand keeps the gallop even when F#m arrives. Practise the change at 80 bpm first.",
             [
                section("Verse", chords: hits("A", "E", "F#m", "D", "A", "E", "F#m", "D"), lyrics: [
                    line("A              E", "Overpass neon on the river"),
                    line("F#m            D", "We were shouting into winter"),
                    line("A              E", "Cheap tickets and a borrowed van"),
                    line("F#m            D", "Learning how a chorus lands")
                ]),
                section("Chorus", chords: hits("D", "A", "E", "F#m", "D", "A", "E", "A"), lyrics: [
                    line("D              A", "Hold the line, hold the line"),
                    line("E              F#m", "Every light is ours tonight"),
                    line("D              A", "Gallop under the refrain"),
                    line("E              A", "Play it loud and play it plain")
                ])
             ]),
        song("late-checkout", "Late Checkout", 2022, "Alt-pop", "E", 1, 92, "4/4", .intermediate, "island", "cover-pop",
             "Capo 1 alt-pop: E shapes sounding in F. Hotel-room storytelling and a lifted pre-chorus.",
             "Capo first fret. Play E, B, C#m, A as if the capo were the nut. Island strum, conversational vocal.",
             [
                section("Verse", chords: hits("E", "B", "C#m", "A", "E", "B", "C#m", "A"), lyrics: [
                    line("E              B", "Late checkout and a folded map"),
                    line("C#m            A", "Your handwriting on a coffee cap"),
                    line("E              B", "I left the capo on the first fret"),
                    line("C#m            A", "So the chorus would sit where you sang it")
                ]),
                section("Chorus", chords: hits("A", "E", "B", "C#m", "A", "E", "B", "E"), lyrics: [
                    line("A              E", "We can leave the key inside"),
                    line("B              C#m", "I still know the change by heart"),
                    line("A              E", "Late checkout, early light"),
                    line("B              E", "Play it once before we start")
                ])
             ]),
        song("diesel-honey", "Diesel and Honey", 2023, "Country-pop", "C", 0, 100, "4/4", .intermediate, "travis-pulse", "cover-country",
             "2023 country-pop with a Travis-style thumb. Sweet changes, dry humour, radio chorus.",
             "Thumb alternates bass. Keep the chorus strummed if fingerstyle tires the hand.",
             [
                section("Intro", chords: hits("C", "G", "Am", "F"), lyrics: [], tab: [
                    bar("C travis", [(5, 3, 1), (3, 0, 0.5), (6, 3, 1), (2, 1, 0.5), (5, 3, 1)]),
                    bar("G travis", [(6, 3, 1), (3, 0, 0.5), (4, 0, 1), (2, 0, 0.5), (6, 3, 1)])
                ]),
                section("Verse", chords: hits("C", "G", "Am", "F", "C", "G", "F", "C"), lyrics: [
                    line("C              G", "Diesel and honey on the same old road"),
                    line("Am             F", "You packed light and I packed chords"),
                    line("C              G", "Thumb on the bass like a second heart"),
                    line("F              C", "We were country with a pop start")
                ]),
                section("Chorus", chords: hits("F", "C", "G", "Am", "F", "C", "G", "C"), lyrics: [
                    line("F              C", "Honey, keep the window down"),
                    line("G              Am", "Every mile is a chorus now"),
                    line("F              C", "If the engine starts to stall"),
                    line("G              C", "I will fingerpick us through it all")
                ])
             ]),
        song("after-the-group-chat", "After the Group Chat", 2024, "Indie rock", "E", 0, 126, "4/4", .intermediate, "driving-or-punk", "cover-indie",
             "2024 indie-rock energy with power-chord TAB and a dry, spoken verse.",
             "Use E5 A5 D5 shapes for the verse riff, then open E A C#m for the chorus bloom.",
             [
                section("Intro", chords: hits("E5", "A5", "D5", "A5"), lyrics: [], tab: [
                    bar("E5", [(6, 0, 0.5), (5, 2, 0.5), (4, 2, 1), (6, 0, 0.5), (5, 2, 0.5), (4, 2, 1)]),
                    bar("A5", [(5, 0, 0.5), (4, 2, 0.5), (3, 2, 1), (5, 0, 0.5), (4, 2, 0.5), (3, 2, 1)])
                ]),
                section("Verse", chords: hits("E5", "A5", "D5", "A5", "E5", "A5", "D5", "E5"), lyrics: [
                    line("E5             A5", "After the group chat goes quiet"),
                    line("D5             A5", "I still hear the typing light"),
                    line("E5             A5", "Power chords and a cheap delay"),
                    line("D5             E5", "Saying what the thread would not say")
                ]),
                section("Chorus", chords: hits("E", "B", "C#m", "A", "E", "B", "C#m", "E"), lyrics: [
                    line("E              B", "Say it out loud, say it in time"),
                    line("C#m            A", "I would rather miss a rhyme"),
                    line("E              B", "Than leave the chorus in a draft"),
                    line("C#m            E", "Play it once and let it last")
                ])
             ]),
        song("borrowed-jacket", "Borrowed Jacket", 2025, "Bedroom folk", "A", 0, 74, "4/4", .beginner, "old-faithful", "cover-current",
             "2025 bedroom folk. Am colour, Old Faithful strum, close-miked lyric.",
             "Keep the missing strums moving. Am to F needs a relaxed barre or the easy xx3211 voicing.",
             [
                section("Verse", chords: hits("Am", "F", "C", "G", "Am", "F", "C", "G"), lyrics: [
                    line("Am             F", "Borrowed jacket on the chair"),
                    line("C              G", "Colder than the morning air"),
                    line("Am             F", "I wrote the verse in pencil first"),
                    line("C              G", "Then played it till the chorus hurt")
                ]),
                section("Chorus", chords: hits("F", "C", "G", "Am", "F", "C", "G", "Am"), lyrics: [
                    line("F              C", "Leave it hanging by the door"),
                    line("G              Am", "I will learn the second floor"),
                    line("F              C", "Every quiet song I keep"),
                    line("G              Am", "Is a jacket I still need")
                ])
             ]),
        song("signal-fire", "Signal Fire", 2026, "Current indie", "D", 0, 98, "4/4", .intermediate, "island", "cover-current",
             "A 2026 current-room study: syncopated island strum, Dsus colour, and a stacked chorus.",
             "Use Dsus2 as a lift into D. The chorus wants a slightly wider right hand.",
             [
                section("Intro", chords: hits("Dsus2", "D", "G", "A"), lyrics: [], tab: [
                    bar("Dsus2", [(4, 0, 1), (3, 2, 0.5), (2, 3, 0.5), (1, 0, 1), (2, 3, 1)]),
                    bar("walk", [(4, 0, 0.5), (4, 2, 0.5), (3, 2, 0.5), (3, 0, 0.5), (2, 0, 1), (1, 2, 1)])
                ]),
                section("Verse", chords: hits("D", "A", "Bm", "G", "D", "A", "G", "D"), lyrics: [
                    line("D              A", "Signal fire on the ridge tonight"),
                    line("Bm             G", "Phone face down and the hallway light"),
                    line("D              A", "I still tune to concert A"),
                    line("G              D", "Then bend the year the other way")
                ]),
                section("Chorus", chords: hits("G", "D", "A", "Bm", "G", "Dsus2", "A", "D"), lyrics: [
                    line("G              D", "If you see the signal, answer"),
                    line("A              Bm", "I am not done with the ember"),
                    line("G              Dsus2", "Current year, older hands"),
                    line("A              D", "Same six strings, new plans")
                ])
             ]),
        song("night-shift-coffee", "Night Shift Coffee", 2016, "R&B guitar", "C", 0, 82, "4/4", .intermediate, "ballad", "cover-pop",
             "Extended chords for late-night R&B guitar: Cmaj7, Am7, Fmaj7, G.",
             "Voice-lead with the smallest finger motion. Keep the strum almost like a brush.",
             [
                section("Verse", chords: hits("Cmaj7", "Am7", "Fmaj7", "G", "Cmaj7", "Am7", "Fmaj7", "G"), lyrics: [
                    line("Cmaj7          Am7", "Night shift coffee, second cup"),
                    line("Fmaj7          G", "Neon writing, looking up"),
                    line("Cmaj7          Am7", "Sevenths make the room feel kind"),
                    line("Fmaj7          G", "Leave the third string just behind")
                ]),
                section("Chorus", chords: hits("Fmaj7", "Cmaj7", "Am7", "G", "Fmaj7", "Cmaj7", "G", "Cmaj7"), lyrics: [
                    line("Fmaj7          Cmaj7", "Stay until the chorus cools"),
                    line("Am7            G", "I can play the quieter rules"),
                    line("Fmaj7          Cmaj7", "No need to shout the changes"),
                    line("G              Cmaj7", "Just let the colour arrange it")
                ])
             ]),
        song("salt-on-the-aux", "Salt on the Aux", 2021, "Surf-pop", "E", 0, 132, "4/4", .intermediate, "down-up-8", "cover-pop",
             "Bright surf-pop eighths, E major sparkle, and a single-note TAB hook.",
             "Keep eighths even. The hook is picked, not strummed.",
             [
                section("Intro", chords: hits("E", "A", "B", "E"), lyrics: [], tab: [
                    bar("surf", [(1, 0, 0.5), (1, 2, 0.5), (1, 4, 0.5), (1, 2, 0.5), (2, 0, 0.5), (2, 2, 0.5), (1, 0, 1)]),
                    bar("answer", [(1, 4, 0.5), (1, 2, 0.5), (1, 0, 1), (2, 0, 0.5), (2, 2, 0.5), (1, 0, 1)])
                ]),
                section("Verse", chords: hits("E", "A", "B", "E", "E", "A", "B", "E"), lyrics: [
                    line("E              A", "Salt on the aux and the windows cracked"),
                    line("B              E", "Every eighth note leaning back"),
                    line("E              A", "Summer songs still work in rain"),
                    line("B              E", "If the right hand stays the same")
                ]),
                section("Chorus", chords: hits("A", "E", "B", "E", "A", "E", "B", "E"), lyrics: [
                    line("A              E", "Turn it up, turn it clean"),
                    line("B              E", "Brightest chorus we have seen"),
                    line("A              E", "Salt on the aux, salt on the strings"),
                    line("B              E", "Play the hook the shoreline sings")
                ])
             ]),
        song("copper-hour", "Copper Hour", 2018, "Fingerstyle folk", "D", 0, 72, "3/4", .advanced, "six-eight", "cover-folk",
             "3/4 fingerstyle folk. Waltz pulse, inner voices, and a patient melody.",
             "Thumb on 1, fingers on 2 and 3. Count the waltz out loud until the hands agree.",
             [
                section("Intro", chords: hits("D", "G", "A", "D"), lyrics: [], tab: [
                    bar("D waltz", [(4, 0, 1), (2, 3, 1), (1, 2, 1)]),
                    bar("G waltz", [(6, 3, 1), (3, 0, 1), (1, 3, 1)])
                ]),
                section("Verse", chords: [
                    ChordHit(name: "D", beats: 3), ChordHit(name: "G", beats: 3),
                    ChordHit(name: "A", beats: 3), ChordHit(name: "D", beats: 3)
                ], lyrics: [
                    line("D        G", "Copper hour on the hill"),
                    line("A        D", "Every waltz a smaller thrill"),
                    line("D        G", "Thumb keeps walking, fingers sing"),
                    line("A        D", "Three beats, one ringing string")
                ])
             ]),
        song("metro-rain", "Metro Rain", 2023, "Indie 6/8", "E", 0, 58, "6/8", .intermediate, "six-eight", "cover-indie",
             "6/8 indie sway from 2023. Compound pulse, Em colour, cinematic chorus.",
             "Feel two big beats per bar. Do not flatten 6/8 into 4/4.",
             [
                section("Verse", chords: [
                    ChordHit(name: "Em", beats: 6), ChordHit(name: "C", beats: 6),
                    ChordHit(name: "G", beats: 6), ChordHit(name: "D", beats: 6)
                ], lyrics: [
                    line("Em                  C", "Metro rain on the glass again"),
                    line("G                   D", "Six eight sway and a patient friend"),
                    line("Em                  C", "I count the drops instead of bars"),
                    line("G                   D", "Then land the chorus under stars")
                ]),
                section("Chorus", chords: [
                    ChordHit(name: "C", beats: 6), ChordHit(name: "G", beats: 6),
                    ChordHit(name: "D", beats: 6), ChordHit(name: "Em", beats: 6)
                ], lyrics: [
                    line("C                   G", "Sway, do not hurry"),
                    line("D                   Em", "The rain already knows the story")
                ])
             ]),
        song("sunday-algorithm", "Sunday Algorithm", 2024, "Anthem acoustic", "G", 0, 72, "4/4", .beginner, "worship-swell", "cover-current",
             "Wide acoustic swell. Modern anthem writing without rushing the lift.",
             "Grow the right hand through the bar. Save the loudest strum for the last chorus.",
             [
                section("Verse", chords: hits("G", "D", "Em", "C", "G", "D", "C", "G"), lyrics: [
                    line("G              D", "Sunday algorithm, quiet room"),
                    line("Em             C", "Same four chords, a little more truth"),
                    line("G              D", "I do not need a bigger band"),
                    line("C              G", "Just a swell I understand")
                ]),
                section("Chorus", chords: hits("C", "G", "D", "Em", "C", "G", "D", "G"), lyrics: [
                    line("C              G", "Open the hand, open the line"),
                    line("D              Em", "Let the last chorus take its time"),
                    line("C              G", "If the room starts to sing along"),
                    line("D              G", "You already know the song")
                ])
             ])
    ]

    static func song(id: String) -> Song? {
        all.first(where: { $0.id == id })
    }

    private static func song(_ id: String, _ title: String, _ year: Int, _ style: String, _ key: String,
                             _ capo: Int, _ bpm: Int, _ meter: String, _ level: SkillLevel, _ strum: String,
                             _ cover: String, _ blurb: String, _ coach: String, _ sections: [SongSection]) -> Song {
        let resolved = strum == "driving-or-punk" ? "punk-8" : strum
        return Song(id: id, title: title, year: year, style: style, key: key, capo: capo, bpm: bpm,
                    timeSignature: meter, level: level, strumID: resolved, cover: cover, blurb: blurb,
                    coach: coach, sections: sections)
    }

    private static func section(_ name: String, chords: [ChordHit], lyrics: [LyricLine], tab: [TabBar] = []) -> SongSection {
        SongSection(name: name, chords: chords, lyrics: lyrics, tab: tab)
    }

    private static func hits(_ names: String...) -> [ChordHit] {
        names.map { ChordHit(name: $0, beats: 4) }
    }

    private static func line(_ chords: String, _ lyric: String) -> LyricLine {
        LyricLine(chordLine: chords, lyric: lyric)
    }

    private static func bar(_ label: String, _ notes: [(Int, Int, Double)]) -> TabBar {
        TabBar(label: label, notes: notes.map { TabNote(string: $0.0, fret: $0.1, eighths: $0.2) })
    }
}

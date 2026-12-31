import AppKit
import Combine
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class StudioStore: ObservableObject {
    @Published var workspace: Workspace = .library
    @Published var selectedSongID: String = SongCatalog.all[0].id
    @Published var selectedLessonID: String = LessonCatalog.all[0].id
    @Published var selectedStrumID: String = StrumCatalog.all[0].id
    @Published var selectedChordName: String = "G"
    @Published var query: String = ""
    @Published var yearFilter: Int? = nil
    @Published var levelFilter: SkillLevel? = nil

    @Published var isPlaying = false
    @Published var metronomeOn = true
    @Published var bpm: Double = 84
    @Published var speed: Double = 1
    @Published var currentSlot = 0
    @Published var currentBeatLabel = "1"
    @Published var songChordIndex = 0
    @Published var songSectionIndex = 0
    @Published var loopSong = true
    @Published var transpose = 0

    @Published var written: WrittenSong = WrittenSong()
    @Published var songbook: [WrittenSong] = []
    @Published var imported: [ImportedChart] = []
    @Published var libraryFilter: LibraryFilter = .all
    @Published var status = "Ready"
    @Published var practiceSessions = 0
    @Published var completedLessons: Set<String> = []

    private var timer: Timer?
    private var slotElapsed: TimeInterval = 0
    private let audio = GuitarAudioEngine.shared
    private let defaults = UserDefaults.standard

    init() {
        audio.start()
        load()
        bpm = Double(selectedSong.bpm)
    }

    var selectedSong: Song {
        if let importedMatch = imported.first(where: { $0.song.id == selectedSongID }) {
            return importedMatch.song
        }
        if let writtenMatch = songbook.first(where: { $0.id.uuidString == selectedSongID }) {
            return writtenMatch.asSong()
        }
        return SongCatalog.song(id: selectedSongID) ?? SongCatalog.all[0]
    }

    var isImportedSelection: Bool {
        imported.contains(where: { $0.song.id == selectedSongID })
    }

    var chartSong: Song {
        let aligned = ChartFollow.aligned(selectedSong, followDisplayed: isImportedSelection)
        return ChordLibrary.transposed(aligned, by: transpose)
    }

    func nudgeTranspose(_ delta: Int) {
        let next = max(-11, min(11, transpose + delta))
        guard next != transpose else { return }
        selectedChordName = ChordLibrary.transposeChord(selectedChordName, by: next - transpose)
        transpose = next
    }

    func resetTranspose() {
        guard transpose != 0 else { return }
        selectedChordName = ChordLibrary.transposeChord(selectedChordName, by: -transpose)
        transpose = 0
    }

    var selectedLesson: Lesson {
        LessonCatalog.all.first(where: { $0.id == selectedLessonID }) ?? LessonCatalog.all[0]
    }

    var selectedStrum: StrumPattern {
        StrumCatalog.pattern(id: selectedStrumID)
    }

    var filteredSongs: [Song] {
        guard libraryFilter != .imported else { return [] }
        return SongCatalog.all.filter { song in
            let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty || song.title.lowercased().contains(q) || song.style.lowercased().contains(q) || song.key.lowercased() == q
            let matchesYear = yearFilter == nil || song.year == yearFilter
            let matchesLevel = levelFilter == nil || song.level == levelFilter
            return matchesQuery && matchesYear && matchesLevel
        }
    }

    var filteredImported: [ImportedChart] {
        guard libraryFilter != .catalog else { return [] }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return imported.filter { chart in
            q.isEmpty
                || chart.song.title.lowercased().contains(q)
                || chart.artist.lowercased().contains(q)
                || chart.song.key.lowercased() == q
                || chart.sourceName.lowercased().contains(q)
        }
    }

    var years: [Int] { Array(Set(SongCatalog.all.map(\.year))).sorted() }

    func selectSong(_ song: Song) {
        stop()
        selectedSongID = song.id
        transpose = 0
        bpm = Double(song.bpm)
        selectedStrumID = song.strumID
        selectedChordName = chartSong.chordNames.first ?? "G"
        songChordIndex = 0
        songSectionIndex = 0
        if let sectionBPM = song.sections.first?.sectionBPM {
            bpm = Double(sectionBPM)
        }
        workspace = .library
    }

    func selectLesson(_ lesson: Lesson) {
        selectedLessonID = lesson.id
        if let strum = lesson.relatedStrumID { selectedStrumID = strum }
        if let first = lesson.relatedSongIDs.first {
            selectedSongID = first
            transpose = 0
        }
        workspace = .lessons
    }

    func togglePlay() {
        isPlaying ? stop() : play()
    }

    func play() {
        audio.start()
        isPlaying = true
        currentSlot = 0
        slotElapsed = 0
        if workspace == .library || workspace == .lessons,
           selectedSong.sections.indices.contains(songSectionIndex),
           let sectionBPM = selectedSong.sections[songSectionIndex].sectionBPM {
            bpm = Double(sectionBPM)
        }
        fireSlot()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        status = "Playing"
    }

    func stop() {
        isPlaying = false
        timer?.invalidate()
        timer = nil
        audio.stopAll()
        currentSlot = 0
        status = "Stopped"
    }

    func hearChord(_ name: String) {
        selectedChordName = name
        audio.strum(ChordLibrary.voicedNotes(for: name, capo: selectedSong.capo), upward: false, velocity: 0.74, spreadMs: 13)
    }

    func hearSelectedChord() {
        hearChord(selectedChordName)
    }

    func markLessonDone() {
        completedLessons.insert(selectedLesson.id)
        save()
        status = "Lesson marked complete"
    }

    func saveWritten() {
        written.updated = Date()
        if let index = songbook.firstIndex(where: { $0.id == written.id }) {
            songbook[index] = written
        } else {
            songbook.insert(written, at: 0)
        }
        save()
        status = "Saved \(written.title)"
    }

    func newWritten() {
        written = WrittenSong()
        workspace = .write
        status = "New song"
    }

    func loadWritten(_ song: WrittenSong) {
        written = song
        workspace = .write
    }

    func applyProgression(_ chords: [String]) {
        for i in written.sections.indices {
            written.sections[i].chords = chords.map { ChordHit(name: $0, beats: 4) }
            written.sections[i].lyrics = [
                LyricLine(chordLine: chords.joined(separator: "    "), lyric: written.sections[i].lyrics.first?.lyric ?? "")
            ]
        }
        status = "Progression applied"
    }

    func suggestProgression() {
        let options: [String: [[String]]] = [
            "G": [["G", "D", "Em", "C"], ["G", "Cadd9", "Em7", "D"], ["Em", "C", "G", "D"]],
            "C": [["C", "G", "Am", "F"], ["Cmaj7", "Am7", "Fmaj7", "G"], ["Am", "F", "C", "G"]],
            "D": [["D", "A", "Bm", "G"], ["D", "G", "A", "D"], ["Dsus2", "D", "G", "A"]],
            "A": [["A", "E", "F#m", "D"], ["Am", "F", "C", "G"]],
            "E": [["E", "B", "C#m", "A"], ["Em", "C", "G", "D"], ["E5", "A5", "D5", "A5"]],
            "Am": [["Am", "F", "C", "G"], ["Am", "G", "F", "E"]]
        ]
        let pool = options[written.key] ?? options["G"]!
        applyProgression(pool.randomElement() ?? ["G", "D", "Em", "C"])
    }

    func exportChart4K() {
        let song = workspace == .write ? written.asSong() : chartSong
        guard let image = ChartRenderer.render(song: song, strum: song.strumPattern(forSection: 0)) else {
            status = "Could not render chart"
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "\(song.title.replacingOccurrences(of: " ", with: "-"))-4K.png"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? image.write(to: url)
            status = "Exported 4K chart"
        }
    }

    func exportLibraryPlate() {
        guard let image = ChartRenderer.renderAtlas() else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "GuitarMate-Chord-Atlas-4K.png"
        if panel.runModal() == .OK, let url = panel.url {
            try? image.write(to: url)
            status = "Exported 4K atlas"
        }
    }

    func completePractice() {
        practiceSessions += 1
        save()
        status = "Practice session logged"
    }

    func requestImport() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = TranscriptionImporter.allowedExtensions.compactMap { UTType(filenameExtension: $0) } + [.plainText, .json, .text, .pdf]
        panel.message = "Import a PDF, chord chart, ChordPro, tab, or Guitar Mate JSON."
        panel.prompt = "Import"
        guard panel.runModal() == .OK else { return }
        importFiles(panel.urls)
    }

    func importFiles(_ urls: [URL]) {
        var added = 0
        var convertedPDFs = 0
        var failed: [String] = []
        var failureReason = ""
        for url in urls {
            guard TranscriptionImporter.canImport(url) else {
                failed.append(url.lastPathComponent)
                continue
            }
            do {
                let chart = try TranscriptionImporter.importFile(at: url)
                imported.insert(chart, at: 0)
                added += 1
                if url.pathExtension.lowercased() == "pdf" { convertedPDFs += 1 }
                selectedSongID = chart.song.id
                transpose = 0
                bpm = Double(chart.song.bpm)
                selectedStrumID = chart.song.strumID
                selectedChordName = chart.song.chordNames.first ?? "G"
            } catch {
                failed.append(url.lastPathComponent)
                if failureReason.isEmpty {
                    failureReason = error.localizedDescription
                }
            }
        }
        if added > 0 {
            workspace = .library
            libraryFilter = .imported
            songChordIndex = 0
            songSectionIndex = 0
            save()
        }
        if added > 0 && failed.isEmpty {
            if convertedPDFs == added {
                status = added == 1 ? "Converted PDF and saved it to the list" : "Converted \(added) PDFs and saved them to the list"
            } else {
                status = added == 1 ? "Imported 1 transcription" : "Imported \(added) transcriptions"
            }
        } else if added > 0 {
            status = "Imported \(added). Could not read \(failed.joined(separator: ", "))"
        } else if !failureReason.isEmpty {
            status = failureReason
        } else {
            status = "No transcriptions imported"
        }
    }

    func removeSelectedImport() {
        removeImport(selectedSongID)
    }

    func removeImport(_ songID: String) {
        guard let index = imported.firstIndex(where: { $0.song.id == songID }) else { return }
        let title = imported[index].song.title
        let wasSelected = selectedSongID == songID
        imported.remove(at: index)
        if wasSelected {
            if isPlaying { stop() }
            selectedSongID = imported.first?.song.id ?? SongCatalog.all[0].id
            transpose = 0
            songChordIndex = 0
            songSectionIndex = 0
            bpm = Double(selectedSong.bpm)
            selectedStrumID = selectedSong.strumID
            selectedChordName = selectedSong.chordNames.first ?? "G"
        }
        save()
        status = "Removed \(title)"
    }

    private func tick() {
        guard isPlaying else { return }
        let pattern = activePattern
        let slots = max(pattern.slots.count, 1)
        let slotsPerBar = max(1, pattern.slotsPerBar)
        let beatsPerBar = pattern.timeSignature.hasPrefix("6/8") || pattern.timeSignature.hasPrefix("3/4") ? 3.0 : 4.0
        let slotDuration = (60.0 / (bpm * speed)) * (beatsPerBar / Double(slotsPerBar))
        slotElapsed += 1.0 / 60.0
        if slotElapsed >= slotDuration {
            slotElapsed -= slotDuration
            currentSlot = (currentSlot + 1) % slots
            if currentSlot % slotsPerBar == 0 {
                let section = songSectionIndex
                advanceHarmony()
                if section != songSectionIndex { currentSlot = 0 }
            }
            guard isPlaying else { return }
            fireSlot()
        }
    }

    private var activePattern: StrumPattern {
        switch workspace {
        case .strum, .practice: selectedStrum
        case .write: StrumCatalog.pattern(id: written.strumID)
        default: chartSong.strumPattern(forSection: songSectionIndex)
        }
    }

    private func fireSlot() {
        let pattern = activePattern
        guard pattern.slots.indices.contains(currentSlot) else { return }
        let slot = pattern.slots[currentSlot]
        currentBeatLabel = slot.count
        if metronomeOn && (slot.count == "1" || slot.count == "2" || slot.count == "3" || slot.count == "4") {
            audio.click(accent: slot.count == "1")
        }
        let chord = currentChordName()
        selectedChordName = chord
        let capo = workspace == .write ? written.capo : chartSong.capo
        let voicing = ChordLibrary.voicedNotes(for: chord, capo: capo)
        let picked = (workspace == .library || workspace == .lessons) && chartSong.isPicked(section: songSectionIndex)
        if picked {
            playPickedSlot(slot, voicing: voicing)
            return
        }
        switch slot.stroke {
        case .down:
            audio.strum(voicing, upward: false, velocity: slot.accent ? 0.9 : 0.7, spreadMs: 16)
        case .up:
            audio.strum(voicing, upward: true, velocity: slot.accent ? 0.68 : 0.5, spreadMs: 10)
        case .bass:
            if let first = voicing.first { audio.pluck(string: first.string, midi: first.midi, velocity: 0.84) }
        case .mute:
            audio.mute(voicing, velocity: 0.34)
        case .rest:
            break
        }
    }

    private func playPickedSlot(_ slot: StrumSlot, voicing: [(string: Int, midi: Int)]) {
        guard slot.stroke != .rest, !voicing.isEmpty else { return }
        // Capo is already in the MIDI note, so a picked section sounds in the chart key.
        let ordered = slot.stroke == .up ? Array(voicing.reversed()) : voicing
        let note = ordered[currentSlot % ordered.count]
        audio.pluck(string: note.string, midi: note.midi, velocity: slot.stroke == .down ? 0.78 : 0.58)
    }

    private func currentChordName() -> String {
        if workspace == .strum || workspace == .practice || workspace == .chords {
            return selectedChordName
        }
        let song = workspace == .write ? written.asSong() : chartSong
        guard song.sections.indices.contains(songSectionIndex) else { return "G" }
        let chords = song.sections[songSectionIndex].chords
        guard chords.indices.contains(songChordIndex) else { return chords.first?.name ?? "G" }
        return chords[songChordIndex].name
    }

    private func advanceHarmony() {
        guard workspace == .library || workspace == .write || workspace == .lessons else { return }
        let song = workspace == .write ? written.asSong() : chartSong
        guard song.sections.indices.contains(songSectionIndex) else { return }
        let chords = song.sections[songSectionIndex].chords
        songChordIndex += 1
        if songChordIndex >= chords.count {
            songChordIndex = 0
            songSectionIndex += 1
            if songSectionIndex >= song.sections.count {
                songSectionIndex = 0
                if !loopSong { stop() }
            }
            if workspace != .write,
               song.sections.indices.contains(songSectionIndex),
               let sectionBPM = song.sections[songSectionIndex].sectionBPM {
                bpm = Double(sectionBPM)
            }
        }
    }

    private func save() {
        defaults.set(practiceSessions, forKey: "practiceSessions")
        defaults.set(Array(completedLessons), forKey: "completedLessons")
        if let data = try? JSONEncoder().encode(songbook) {
            defaults.set(data, forKey: "songbook")
        }
        persistImported()
    }

    private func load() {
        practiceSessions = defaults.integer(forKey: "practiceSessions")
        if let lessons = defaults.array(forKey: "completedLessons") as? [String] {
            completedLessons = Set(lessons)
        }
        if let data = defaults.data(forKey: "songbook"),
           let decoded = try? JSONDecoder().decode([WrittenSong].self, from: data) {
            songbook = decoded
        }
        if let data = try? Data(contentsOf: importedStoreURL()),
           let decoded = try? JSONDecoder().decode([ImportedChart].self, from: data) {
            imported = decoded.map { chart in
                var copy = chart
                copy.song.blurb = ""
                copy.song.coach = ""
                return copy
            }
        }
    }

    private func persistImported() {
        let url = importedStoreURL()
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(imported) {
            try? data.write(to: url, options: .atomic)
        }
    }

    private func importedStoreURL() -> URL {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return root.appendingPathComponent("GuitarMate/imported-charts.json")
    }
}

enum LibraryFilter: String, CaseIterable, Identifiable {
    case all, catalog, imported
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: "All"
        case .catalog: "Studies"
        case .imported: "Imported"
        }
    }
}

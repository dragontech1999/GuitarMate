import SwiftUI

struct LibraryWorkspace: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 8) {
            songList
                .panelChrome([AppTheme.Accent.selection, AppTheme.Border.primaryColor, AppTheme.Accent.violet])
                .frame(width: 300)
            songDetail
                .panelChrome([AppTheme.Accent.violet, AppTheme.Accent.primary.opacity(0.56), AppTheme.Accent.selection], cut: 12, focused: true)
            inspector
                .panelChrome([AppTheme.Accent.selection, AppTheme.Accent.amber, AppTheme.Accent.pink])
                .frame(width: 300)
        }
    }

    private var songList: some View {
        VStack(spacing: 0) {
            PanelHeader(icon: "music.note.list", title: "Song library")
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    TextField("Search title, artist, key", text: $store.query)
                        .textFieldStyle(.roundedBorder)
                    Button("Import") { store.requestImport() }
                        .buttonStyle(StudioButtonStyle(prominent: true))
                }
                HStack {
                    ForEach(LibraryFilter.allCases) { filter in
                        filterChip(filter.label, selected: store.libraryFilter == filter) {
                            store.libraryFilter = filter
                        }
                    }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        filterChip("All years", selected: store.yearFilter == nil) { store.yearFilter = nil }
                        ForEach(store.years, id: \.self) { year in
                            filterChip(String(year), selected: store.yearFilter == year) { store.yearFilter = year }
                        }
                    }
                }
                HStack {
                    ForEach(SkillLevel.allCases) { level in
                        filterChip(level.label, selected: store.levelFilter == level) {
                            store.levelFilter = store.levelFilter == level ? nil : level
                        }
                    }
                }
            }
            .padding(10)
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(store.filteredSongs) { song in
                        Button { store.selectSong(song) } label: {
                            HStack(spacing: 10) {
                                ArtworkView(name: song.cover)
                                    .frame(width: 46, height: 46)
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(song.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(AppTheme.Text.primaryColor)
                                    Text("\(song.year)  ·  \(song.style)  ·  \(song.key)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(AppTheme.Text.secondaryColor)
                                }
                                Spacer()
                            }
                            .padding(8)
                            .background(store.selectedSongID == song.id ? AppTheme.Accent.selection.opacity(0.14) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .buttonStyle(.plain)
                    }
                    if !store.filteredImported.isEmpty {
                        Text("IMPORTED FILES")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(AppTheme.Accent.lime)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)
                        ForEach(store.filteredImported) { chart in
                            Button { store.selectSong(chart.song) } label: {
                                HStack(spacing: 10) {
                                    ArtworkView(name: chart.song.cover)
                                        .frame(width: 46, height: 46)
                                        .clipShape(RoundedRectangle(cornerRadius: 5))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(chart.song.title)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(AppTheme.Text.primaryColor)
                                        Text(chart.artist.isEmpty ? chart.sourceName : "\(chart.artist)  ·  \(chart.song.key)")
                                            .font(.system(size: 11))
                                            .foregroundStyle(AppTheme.Text.secondaryColor)
                                    }
                                    Spacer()
                                }
                                .padding(8)
                                .background(store.selectedSongID == chart.song.id ? AppTheme.Accent.selection.opacity(0.14) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Delete", role: .destructive) {
                                    store.removeImport(chart.song.id)
                                }
                            }
                        }
                    }
                    if !store.songbook.isEmpty {
                        Text("YOUR SONGBOOK")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(AppTheme.Accent.violet)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)
                        ForEach(store.songbook) { written in
                            Button {
                                store.selectedSongID = written.id.uuidString
                                store.transpose = 0
                                store.bpm = Double(written.bpm)
                                store.selectedStrumID = written.strumID
                            } label: {
                                HStack {
                                    Text(written.title)
                                        .foregroundStyle(AppTheme.Text.primaryColor)
                                    Spacer()
                                    Text(written.key)
                                        .foregroundStyle(AppTheme.Accent.selection)
                                }
                                .padding(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 10)
            }
        }
    }

    private var songDetail: some View {
        let song = store.chartSong
        return VStack(spacing: 0) {
            PanelHeader(icon: "guitars", title: song.title)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 16) {
                            ArtworkView(name: song.cover)
                                .frame(width: 168, height: 168)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(AppTheme.Border.primaryColor))
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(song.year)  ·  \(song.style)")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(AppTheme.Accent.selection)
                                Text(song.title)
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundStyle(AppTheme.Accent.primary)
                                Text("4K study plate")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(AppTheme.Text.tertiaryColor)
                            }
                            Spacer()
                        }

                        if !song.blurb.isEmpty {
                            Text(song.blurb)
                                .foregroundStyle(AppTheme.Text.secondaryColor)
                        }

                        HStack {
                            meta("KEY", song.key)
                            meta("CAPO", "\(song.capo)")
                            meta("BPM", "\(song.bpm)")
                            meta("METER", song.timeSignature)
                            meta("LEVEL", song.level.label)
                        }

                        HStack(spacing: 8) {
                            Text("TRANSPOSE")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundStyle(AppTheme.Text.tertiaryColor)
                            Button("−") { store.nudgeTranspose(-1) }
                                .buttonStyle(StudioButtonStyle())
                            Text(store.transpose == 0 ? "0" : String(format: "%+d", store.transpose))
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(AppTheme.Accent.primary)
                                .frame(minWidth: 28)
                            Button("+") { store.nudgeTranspose(1) }
                                .buttonStyle(StudioButtonStyle())
                            if store.transpose != 0 {
                                Button("Reset") { store.resetTranspose() }
                                    .buttonStyle(StudioButtonStyle())
                            }
                            Spacer()
                        }

                        ForEach(Array(song.sections.enumerated()), id: \.offset) { index, section in
                            let playingHere = store.isPlaying && store.songSectionIndex == index
                            let activeToken = playingHere ? ChartFollow.token(in: section, at: store.songChordIndex) : nil
                            let activeLine = activeLyricIndex(in: section, sectionIndex: index)
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(section.name.uppercased())
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(playingHere ? AppTheme.Accent.selection : AppTheme.Accent.violet)
                                    Spacer()
                                    Text(section.chords.enumerated().map { chordIndex, hit in
                                        playingHere && chordIndex == store.songChordIndex ? "[\(hit.name)]" : hit.name
                                    }.joined(separator: "  "))
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(AppTheme.Accent.timecode)
                                }
                                ForEach(Array(section.lyrics.enumerated()), id: \.offset) { lineIndex, line in
                                    let current = activeLine == lineIndex
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(chordLineText(line.chordLine, active: current ? activeToken?.range : nil))
                                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(AppTheme.Accent.selection)
                                        Text(line.lyric)
                                            .font(.system(size: 15, weight: current ? .semibold : .regular))
                                            .foregroundStyle(current ? AppTheme.Text.primaryColor : AppTheme.Text.primaryColor.opacity(0.86))
                                    }
                                    .padding(.leading, 6)
                                    .overlay(alignment: .leading) {
                                        if current {
                                            Capsule().fill(AppTheme.Accent.amber).frame(width: 2)
                                        }
                                    }
                                    .id(lyricScrollID(section: index, line: lineIndex))
                                }
                                if !section.tab.isEmpty {
                                    TabStaffView(bars: section.tab, activeBar: activeTabIndex(in: section, playing: playingHere))
                                }
                            }
                            .padding(12)
                            .background((playingHere ? AppTheme.Accent.selection.opacity(0.12) : AppTheme.Background.raisedColor.opacity(0.55)), in: RoundedRectangle(cornerRadius: 6))
                            .id(sectionScrollID(index))
                        }
                    }
                    .padding(14)
                }
                .onChange(of: store.songSectionIndex) { _, _ in
                    followPlayback(proxy, song: song)
                }
                .onChange(of: store.songChordIndex) { _, _ in
                    followPlayback(proxy, song: song)
                }
                .onChange(of: store.isPlaying) { _, playing in
                    if playing { followPlayback(proxy, song: song) }
                }
                .onChange(of: store.selectedSongID) { _, _ in
                    proxy.scrollTo(sectionScrollID(0), anchor: .top)
                }
            }
        }
    }

    private func followPlayback(_ proxy: ScrollViewProxy, song: Song) {
        guard store.isPlaying, song.sections.indices.contains(store.songSectionIndex) else { return }
        let section = song.sections[store.songSectionIndex]
        let target: String
        if let line = activeLyricIndex(in: section, sectionIndex: store.songSectionIndex) {
            target = lyricScrollID(section: store.songSectionIndex, line: line)
        } else {
            target = sectionScrollID(store.songSectionIndex)
        }
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.28)) {
                proxy.scrollTo(target, anchor: .center)
            }
        }
    }

    private func activeLyricIndex(in section: SongSection, sectionIndex: Int) -> Int? {
        guard store.isPlaying, store.songSectionIndex == sectionIndex, !section.lyrics.isEmpty else { return nil }
        if let token = ChartFollow.token(in: section, at: store.songChordIndex) { return token.line }
        let chordCount = max(section.chords.count, 1)
        return min(section.lyrics.count - 1, store.songChordIndex * section.lyrics.count / chordCount)
    }

    private func activeTabIndex(in section: SongSection, playing: Bool) -> Int? {
        guard playing, !section.tab.isEmpty, !section.chords.isEmpty else { return nil }
        if section.tab.count == section.chords.count { return store.songChordIndex }
        return min(section.tab.count - 1, store.songChordIndex * section.tab.count / section.chords.count)
    }

    private func chordLineText(_ line: String, active: Range<String.Index>?) -> AttributedString {
        var text = AttributedString(line)
        guard let active,
              let lower = AttributedString.Index(active.lowerBound, within: text),
              let upper = AttributedString.Index(active.upperBound, within: text) else { return text }
        text[lower..<upper].foregroundColor = AppTheme.Accent.amber
        text[lower..<upper].backgroundColor = AppTheme.Accent.amber.opacity(0.22)
        text[lower..<upper].underlineStyle = .single
        return text
    }

    private func sectionScrollID(_ index: Int) -> String { "section-\(index)" }
    private func lyricScrollID(section: Int, line: Int) -> String { "line-\(section)-\(line)" }

    private var inspector: some View {
        let song = store.chartSong
        let pattern = song.strumPattern(forSection: store.songSectionIndex)
        return VStack(spacing: 0) {
            PanelHeader(icon: "slider.horizontal.3", title: "Chart inspector")
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ChordDiagramView(shape: ChordLibrary.shape(named: store.selectedChordName))
                    Button("Hear \(store.selectedChordName)") { store.hearSelectedChord() }
                        .buttonStyle(StudioButtonStyle())
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) {
                        ForEach(song.chordNames, id: \.self) { name in
                            Button { store.hearChord(name) } label: {
                                ChordDiagramView(shape: ChordLibrary.shape(named: name), compact: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    StrumGridView(pattern: pattern, currentSlot: store.currentSlot, playing: store.isPlaying)
                    Button("Open strum coach") {
                        store.selectedStrumID = song.strumID
                        store.workspace = .strum
                    }
                    .buttonStyle(StudioButtonStyle(prominent: true))
                    Button("Export 4K chart") { store.exportChart4K() }
                        .buttonStyle(StudioButtonStyle())
                    Button("Import PDF or transcription…") { store.requestImport() }
                        .buttonStyle(StudioButtonStyle())
                    if store.isImportedSelection {
                        Button("Remove imported chart") { store.removeSelectedImport() }
                            .buttonStyle(StudioButtonStyle())
                    }
                }
                .padding(12)
            }
        }
    }

    private func meta(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppTheme.Text.tertiaryColor)
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppTheme.Accent.primary)
        }
        .padding(8)
        .background(AppTheme.Background.raisedColor, in: RoundedRectangle(cornerRadius: 5))
    }

    private func filterChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .padding(.horizontal, 8)
                .frame(height: 22)
                .foregroundStyle(selected ? AppTheme.Background.baseColor : AppTheme.Text.secondaryColor)
                .background(selected ? AppTheme.Accent.selection : AppTheme.Background.raisedColor)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }
}

struct LessonsWorkspace: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 0) {
                PanelHeader(icon: "book.closed", title: "Curriculum")
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(LessonCatalog.all) { lesson in
                            Button { store.selectLesson(lesson) } label: {
                                HStack {
                                    Text(String(format: "%02d", lesson.number))
                                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                                        .foregroundStyle(AppTheme.Accent.selection)
                                        .frame(width: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lesson.title)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(AppTheme.Text.primaryColor)
                                        Text("\(lesson.level.label)  ·  \(lesson.minutes) min")
                                            .font(.system(size: 11))
                                            .foregroundStyle(AppTheme.Text.secondaryColor)
                                    }
                                    Spacer()
                                    if store.completedLessons.contains(lesson.id) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(AppTheme.Accent.lime)
                                    }
                                }
                                .padding(8)
                                .background(store.selectedLessonID == lesson.id ? AppTheme.Accent.selection.opacity(0.14) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                }
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Border.primaryColor, AppTheme.Accent.violet])
            .frame(width: 300)

            lessonDetail
                .panelChrome([AppTheme.Accent.violet, AppTheme.Accent.primary.opacity(0.56), AppTheme.Accent.selection], cut: 12, focused: true)
        }
    }

    private var lessonDetail: some View {
        let lesson = store.selectedLesson
        return VStack(spacing: 0) {
            PanelHeader(icon: "text.book.closed", title: lesson.title)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ArtworkView(name: lesson.plate)
                        .frame(height: 220)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    Text(lesson.goal)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(AppTheme.Accent.primary)
                    ForEach(Array(lesson.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(AppTheme.Background.baseColor)
                                .frame(width: 22, height: 22)
                                .background(AppTheme.Accent.selection, in: Circle())
                            Text(step)
                                .foregroundStyle(AppTheme.Text.secondaryColor)
                        }
                    }
                    Text("DRILL")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(AppTheme.Accent.amber)
                    Text(lesson.drill)
                        .foregroundStyle(AppTheme.Text.primaryColor)
                    HStack {
                        if let strum = lesson.relatedStrumID {
                            Button("Practise \(StrumCatalog.pattern(id: strum).name)") {
                                store.selectedStrumID = strum
                                store.bpm = Double(StrumCatalog.pattern(id: strum).suggestedBPM)
                                store.workspace = .strum
                            }
                            .buttonStyle(StudioButtonStyle(prominent: true))
                        }
                        ForEach(lesson.relatedSongIDs, id: \.self) { id in
                            if let song = SongCatalog.song(id: id) {
                                Button(song.title) { store.selectSong(song) }
                                    .buttonStyle(StudioButtonStyle())
                            }
                        }
                        Spacer()
                        Button("Mark complete") { store.markLessonDone() }
                            .buttonStyle(StudioButtonStyle())
                    }
                }
                .padding(16)
            }
        }
    }
}

struct ChordsWorkspace: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 0) {
                PanelHeader(icon: "square.grid.3x3", title: "Chord atlas")
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                        ForEach(ChordLibrary.shapes) { shape in
                            Button { store.hearChord(shape.name) } label: {
                                ChordDiagramView(shape: shape, compact: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                }
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Border.primaryColor, AppTheme.Accent.violet], focused: true)

            VStack(spacing: 0) {
                PanelHeader(icon: "photo", title: "4K atlas plate")
                ArtworkView(name: "chord-atlas-4k", fill: false)
                    .padding(12)
                Button("Export 4K atlas") { store.exportLibraryPlate() }
                    .buttonStyle(StudioButtonStyle(prominent: true))
                    .padding(.bottom, 12)
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Accent.amber, AppTheme.Accent.pink])
            .frame(width: 420)
        }
    }
}

struct StrumWorkspace: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 0) {
                PanelHeader(icon: "metronome", title: "Pattern library")
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(StrumCatalog.all) { pattern in
                            Button {
                                store.selectedStrumID = pattern.id
                                store.bpm = Double(pattern.suggestedBPM)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pattern.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(AppTheme.Text.primaryColor)
                                    Text("\(pattern.family)  ·  \(pattern.timeSignature)  ·  \(pattern.suggestedBPM) BPM")
                                        .font(.system(size: 11))
                                        .foregroundStyle(AppTheme.Text.secondaryColor)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8)
                                .background(store.selectedStrumID == pattern.id ? AppTheme.Accent.selection.opacity(0.14) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                }
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Border.primaryColor, AppTheme.Accent.violet])
            .frame(width: 300)

            VStack(spacing: 0) {
                PanelHeader(icon: "hand.draw", title: "Strum coach")
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ArtworkView(name: "lesson-strum")
                            .frame(height: 200)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        Text(store.selectedStrum.summary)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(AppTheme.Accent.primary)
                        StrumGridView(pattern: store.selectedStrum, currentSlot: store.currentSlot, playing: store.isPlaying)
                        ChordDiagramView(shape: ChordLibrary.shape(named: store.selectedChordName))
                        HStack {
                            ForEach(["G", "C", "D", "Em", "Am", "F"], id: \.self) { name in
                                Button(name) { store.hearChord(name) }
                                    .buttonStyle(StudioButtonStyle(prominent: store.selectedChordName == name))
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .panelChrome([AppTheme.Accent.violet, AppTheme.Accent.primary.opacity(0.56), AppTheme.Accent.selection], cut: 12, focused: true)
        }
    }
}

struct WriteWorkspace: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 0) {
                PanelHeader(icon: "pencil.and.outline", title: "Song writing")
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ArtworkView(name: "write-desk")
                            .frame(height: 140)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        labeled("Title") { TextField("Song title", text: $store.written.title) }
                        HStack {
                            labeled("Key") {
                                Picker("Key", selection: $store.written.key) {
                                    ForEach(["G", "C", "D", "A", "E", "Am"], id: \.self) { Text($0).tag($0) }
                                }
                            }
                            labeled("Capo") {
                                Stepper("\(store.written.capo)", value: $store.written.capo, in: 0...7)
                            }
                            labeled("BPM") {
                                Stepper("\(store.written.bpm)", value: $store.written.bpm, in: 48...160)
                            }
                        }
                        labeled("Style") { TextField("Style", text: $store.written.style) }
                        labeled("Strum") {
                            Picker("Strum", selection: $store.written.strumID) {
                                ForEach(StrumCatalog.all) { pattern in
                                    Text(pattern.name).tag(pattern.id)
                                }
                            }
                        }
                        HStack {
                            Button("Suggest progression") { store.suggestProgression() }
                                .buttonStyle(StudioButtonStyle(prominent: true))
                            Button("Save to songbook") { store.saveWritten() }
                                .buttonStyle(StudioButtonStyle())
                            Button("New") { store.newWritten() }
                                .buttonStyle(StudioButtonStyle())
                        }
                    }
                    .padding(12)
                }
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Border.primaryColor, AppTheme.Accent.violet])
            .frame(width: 340)

            VStack(spacing: 0) {
                PanelHeader(icon: "text.alignleft", title: store.written.title)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach($store.written.sections) { $section in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(section.name.uppercased())
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(AppTheme.Accent.violet)
                                TextField("Chords, separated by spaces", text: chordBinding(sectionID: section.id))
                                    .textFieldStyle(.roundedBorder)
                                TextField("Chord line", text: lyricChordBinding(sectionID: section.id))
                                    .textFieldStyle(.roundedBorder)
                                TextField("Lyric", text: lyricBinding(sectionID: section.id), axis: .vertical)
                                    .textFieldStyle(.roundedBorder)
                                    .lineLimit(2...4)
                            }
                            .padding(10)
                            .background(AppTheme.Background.raisedColor.opacity(0.55), in: RoundedRectangle(cornerRadius: 6))
                        }
                        Button("Play this draft") {
                            store.bpm = Double(store.written.bpm)
                            store.selectedStrumID = store.written.strumID
                            store.play()
                        }
                        .buttonStyle(StudioButtonStyle(prominent: true))
                        Button("Export 4K chart") { store.exportChart4K() }
                            .buttonStyle(StudioButtonStyle())
                    }
                    .padding(14)
                }
            }
            .panelChrome([AppTheme.Accent.violet, AppTheme.Accent.primary.opacity(0.56), AppTheme.Accent.selection], cut: 12, focused: true)

            VStack(spacing: 0) {
                PanelHeader(icon: "tray.full", title: "Songbook")
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        if store.songbook.isEmpty {
                            Text("Saved originals appear here.")
                                .foregroundStyle(AppTheme.Text.tertiaryColor)
                                .padding(12)
                        }
                        ForEach(store.songbook) { song in
                            Button { store.loadWritten(song) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(song.title)
                                        .foregroundStyle(AppTheme.Text.primaryColor)
                                    Text("\(song.key)  ·  \(song.bpm) BPM")
                                        .font(.system(size: 11))
                                        .foregroundStyle(AppTheme.Text.secondaryColor)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                }
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Accent.amber, AppTheme.Accent.pink])
            .frame(width: 240)
        }
    }

    private func labeled(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppTheme.Text.tertiaryColor)
            content()
        }
    }

    private func chordBinding(sectionID: String) -> Binding<String> {
        Binding(
            get: {
                store.written.sections.first(where: { $0.id == sectionID })?.chords.map(\.name).joined(separator: " ") ?? ""
            },
            set: { value in
                guard let index = store.written.sections.firstIndex(where: { $0.id == sectionID }) else { return }
                let names = value.split(separator: " ").map(String.init).filter { !$0.isEmpty }
                store.written.sections[index].chords = names.map { ChordHit(name: $0, beats: 4) }
            }
        )
    }

    private func lyricBinding(sectionID: String) -> Binding<String> {
        Binding(
            get: { store.written.sections.first(where: { $0.id == sectionID })?.lyrics.first?.lyric ?? "" },
            set: { value in
                guard let index = store.written.sections.firstIndex(where: { $0.id == sectionID }) else { return }
                let chordLine = store.written.sections[index].lyrics.first?.chordLine ?? ""
                store.written.sections[index].lyrics = [LyricLine(chordLine: chordLine, lyric: value)]
            }
        )
    }

    private func lyricChordBinding(sectionID: String) -> Binding<String> {
        Binding(
            get: { store.written.sections.first(where: { $0.id == sectionID })?.lyrics.first?.chordLine ?? "" },
            set: { value in
                guard let index = store.written.sections.firstIndex(where: { $0.id == sectionID }) else { return }
                let lyric = store.written.sections[index].lyrics.first?.lyric ?? ""
                store.written.sections[index].lyrics = [LyricLine(chordLine: value, lyric: lyric)]
            }
        )
    }
}

struct PracticeWorkspace: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 0) {
                PanelHeader(icon: "waveform", title: "Practice desk")
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ArtworkView(name: "hero-studio")
                            .frame(height: 200)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        Text("Twenty focused minutes")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(AppTheme.Accent.primary)
                        practiceRow("2 min", "Tune and settle the posture.")
                        practiceRow("5 min", "One chord change on the click.")
                        practiceRow("8 min", "One strum pattern at 70% speed, then full tempo.")
                        practiceRow("5 min", "A library chorus, then one original line in Write.")
                        HStack {
                            Button(store.isPlaying ? "Stop session" : "Start session") { store.togglePlay() }
                                .buttonStyle(StudioButtonStyle(prominent: true))
                            Button("Log session") { store.completePractice() }
                                .buttonStyle(StudioButtonStyle())
                        }
                        Text("Sessions logged: \(store.practiceSessions)")
                            .foregroundStyle(AppTheme.Accent.lime)
                        Text("Lessons complete: \(store.completedLessons.count) / \(LessonCatalog.all.count)")
                            .foregroundStyle(AppTheme.Text.secondaryColor)
                    }
                    .padding(16)
                }
            }
            .panelChrome([AppTheme.Accent.violet, AppTheme.Accent.primary.opacity(0.56), AppTheme.Accent.selection], cut: 12, focused: true)

            VStack(spacing: 0) {
                PanelHeader(icon: "metronome", title: "Live pattern")
                VStack(alignment: .leading, spacing: 12) {
                    StrumGridView(pattern: store.selectedStrum, currentSlot: store.currentSlot, playing: store.isPlaying)
                    ChordDiagramView(shape: ChordLibrary.shape(named: store.selectedChordName))
                    Spacer()
                }
                .padding(12)
            }
            .panelChrome([AppTheme.Accent.selection, AppTheme.Accent.amber, AppTheme.Accent.pink])
            .frame(width: 420)
        }
    }

    private func practiceRow(_ time: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(time)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(AppTheme.Accent.selection)
                .frame(width: 52, alignment: .leading)
            Text(text).foregroundStyle(AppTheme.Text.secondaryColor)
        }
    }
}

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: StudioStore

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Group {
                switch store.workspace {
                case .library: LibraryWorkspace()
                case .lessons: LessonsWorkspace()
                case .chords: ChordsWorkspace()
                case .strum: StrumWorkspace()
                case .write: WriteWorkspace()
                case .practice: PracticeWorkspace()
                }
            }
            .padding(8)
            TransportBar()
        }
        .background(StudioBackdrop())
        .preferredColorScheme(.dark)
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            Task { @MainActor in
                var urls: [URL] = []
                for provider in providers {
                    if let url = await loadFileURL(provider) { urls.append(url) }
                }
                if !urls.isEmpty { store.importFiles(urls) }
            }
            return true
        }
    }

    private func loadFileURL(_ provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                if let url = item as? URL {
                    continuation.resume(returning: url)
                } else if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    continuation.resume(returning: url)
                } else if let string = item as? String {
                    continuation.resume(returning: URL(string: string) ?? URL(fileURLWithPath: string))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                if let icon = Artwork.image("icon-1024") {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 22, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                Text("GUITAR MATE")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(AppTheme.Accent.primary)
            }
            Divider().frame(height: 20)
            ForEach(Workspace.allCases) { space in
                WorkspaceChip(title: space.title, icon: space.icon, selected: store.workspace == space) {
                    store.workspace = space
                }
            }
            Spacer()
            Text("2016–2026")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppTheme.Accent.timecode)
            Button("Import") { store.requestImport() }
                .buttonStyle(StudioButtonStyle())
            Button("Export 4K") { store.exportChart4K() }
                .buttonStyle(StudioButtonStyle(prominent: true))
        }
        .padding(.horizontal, 12)
        .frame(height: 51)
        .background(AppTheme.Background.baseColor)
    }
}

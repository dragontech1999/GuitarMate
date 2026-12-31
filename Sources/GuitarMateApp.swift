import SwiftUI

@main
struct GuitarMateApp: App {
    @StateObject private var store = StudioStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 1100, minHeight: 700)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1320, height: 820)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Song") { store.newWritten() }
                    .keyboardShortcut("n")
                Button("Import Transcription…") { store.requestImport() }
                    .keyboardShortcut("o")
            }
            CommandMenu("Studio") {
                Button(store.isPlaying ? "Stop" : "Play") { store.togglePlay() }
                    .keyboardShortcut(.space, modifiers: [])
                Button("Transpose Up") { store.nudgeTranspose(1) }
                    .keyboardShortcut("=", modifiers: [.command])
                Button("Transpose Down") { store.nudgeTranspose(-1) }
                    .keyboardShortcut("-", modifiers: [.command])
                Button("Reset Transpose") { store.resetTranspose() }
                    .keyboardShortcut("0", modifiers: [.command])
                Button("Export 4K Chart…") { store.exportChart4K() }
                    .keyboardShortcut("e")
                Button("Save Song") { store.saveWritten() }
                    .keyboardShortcut("s")
            }
        }
    }
}

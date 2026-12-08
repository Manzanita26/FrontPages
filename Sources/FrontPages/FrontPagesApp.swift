import SwiftUI

@main
struct FrontPagesApp: App {
    // Plain `let`: App is created once. (SwiftUI's @State is a macro needing Xcode's plugin; we build with SwiftPM.)
    private let model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            Image(systemName: "newspaper")
        }

        Window("FrontPages Settings", id: "settings") {
            SettingsView(model: model)
        }
        .windowResizability(.contentMinSize)
    }
}

struct MenuContent: View {
    @Bindable var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(model.status)
        Divider()
        Button("Download Now") { model.runNow() }.disabled(model.isRunning)
        Button("Open FrontPages Folder") { model.openFolder() }
        Button("Settings…") {
            openWindow(id: "settings")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")
        Divider()
        Button("Quit FrontPages") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}

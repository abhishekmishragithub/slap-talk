import SwiftUI
import AppKit

// Switches between the two main-window design modes (Brutal / Her).
struct RootView: View {
    @EnvironmentObject var coord: Coordinator
    var body: some View {
        Group {
            if coord.designMode == "her" {
                HerContentView()
            } else {
                ContentView()
            }
        }
    }
}

@main
struct SlapTalkApp: App {
    @StateObject private var coordinator = Coordinator()
    @State private var widgetOpen: Bool = false

    var body: some Scene {
        // Main window
        WindowGroup("SlapTalk") {
            RootView()
                .environmentObject(coordinator)
                .frame(width: 480, height: 700)
                .onAppear { setupMainWindow() }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)

        // Floating widget — small always-on-top HUD
        Window("Widget", id: "widget") {
            WidgetView()
                .environmentObject(coordinator)
                .frame(width: 376, height: 116)
                .onAppear { setupWidgetWindow() }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.topTrailing)

        // Menu bar — pass coordinator directly (EnvironmentObject can flake
        // inside MenuBarExtra .menu style on macOS 13/14)
        MenuBarExtra("SlapTalk", systemImage: "hand.raised.slash.fill") {
            MenuBarMenu(coord: coordinator)
        }
        .menuBarExtraStyle(.menu)
    }

    // MARK: - Window chrome

    private func setupMainWindow() {
        DispatchQueue.main.async {
            for w in NSApplication.shared.windows
                where w.title == "SlapTalk" || w.identifier?.rawValue == "main" {
                    w.titlebarAppearsTransparent = true
                    w.isMovableByWindowBackground = true
                    w.standardWindowButton(.zoomButton)?.isHidden = true
                    w.styleMask.remove(.resizable)
                    w.backgroundColor = NSColor(calibratedRed: 0.985, green: 0.945,
                                                blue: 0.860, alpha: 1)
                    w.appearance = NSAppearance(named: .aqua)
            }
        }
    }

    private func setupWidgetWindow() {
        DispatchQueue.main.async {
            for w in NSApplication.shared.windows
                where w.identifier?.rawValue == "widget" {
                    w.titlebarAppearsTransparent = true
                    w.titleVisibility = .hidden
                    w.styleMask.insert(.borderless)
                    w.styleMask.remove(.resizable)
                    w.standardWindowButton(.closeButton)?.isHidden = true
                    w.standardWindowButton(.miniaturizeButton)?.isHidden = true
                    w.standardWindowButton(.zoomButton)?.isHidden = true
                    w.isMovableByWindowBackground = true
                    w.level = .floating
                    w.collectionBehavior = [.canJoinAllSpaces, .stationary]
                    w.backgroundColor = .clear
                    w.isOpaque = false
                    w.hasShadow = false
                    // Bottom-right corner by default
                    if let screen = NSScreen.main {
                        let f = screen.visibleFrame
                        let size = w.frame.size
                        let origin = CGPoint(x: f.maxX - size.width - 24,
                                             y: f.minY + 24)
                        w.setFrameOrigin(origin)
                    }
            }
        }
    }
}

// MARK: - Menu bar dropdown
//
// Uses @ObservedObject directly (NOT EnvironmentObject) because MenuBarExtra
// menu style sometimes drops environment objects on macOS 13/14 and the
// buttons silently no-op. Direct ObservedObject works reliably.

struct MenuBarMenu: View {
    @ObservedObject var coord: Coordinator
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        // Flat personality buttons — flatter menus are more reliable than nested.
        Section("Personality") {
            ForEach(coord.availablePersonalities, id: \.self) { id in
                Button {
                    coord.personalityID = id
                } label: {
                    if coord.personalityID == id {
                        Label(label(for: id), systemImage: "checkmark.circle.fill")
                    } else {
                        Label(label(for: id), systemImage: "circle")
                    }
                }
            }
        }

        Divider()

        Button("Show Main Window") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Button(widgetIsOpen ? "Hide Floating Widget" : "Show Floating Widget") {
            toggleWidget()
        }

        Divider()

        Button(coord.listening ? "Stop Listening" : "Start Listening") {
            if coord.listening { coord.stopListening() } else { coord.startListening() }
        }
        Button("Reset Mood") { coord.resetEverything() }
        if coord.isQuit {
            Button("Revive") { coord.resetEverything() }
        }

        Divider()

        Section("Design") {
            Button {
                coord.designMode = "brutal"
            } label: {
                if coord.designMode == "brutal" {
                    Label("Brutal", systemImage: "checkmark.circle.fill")
                } else {
                    Label("Brutal", systemImage: "circle")
                }
            }
            Button {
                coord.designMode = "her"
            } label: {
                if coord.designMode == "her" {
                    Label("Her", systemImage: "checkmark.circle.fill")
                } else {
                    Label("Her", systemImage: "circle")
                }
            }
        }

        Divider()

        Button("Quit SlapTalk") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private var widgetIsOpen: Bool {
        NSApplication.shared.windows.contains {
            $0.identifier?.rawValue == "widget" && $0.isVisible
        }
    }

    private func toggleWidget() {
        let widgets = NSApplication.shared.windows.filter {
            $0.identifier?.rawValue == "widget"
        }
        if let w = widgets.first(where: { $0.isVisible }) {
            w.close()
        } else {
            openWindow(id: "widget")
        }
    }

    private func label(for id: String) -> String {
        ManifestStore.shared.manifest.personalities[id]?.label ?? id
    }
}

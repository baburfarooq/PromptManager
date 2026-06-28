import SwiftUI
import AppKit
import Carbon.HIToolbox

@main
struct PromptManagerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Settings window (⌘, from the menu-bar menu)
        Settings {
            SettingsView()
                .environmentObject(appDelegate.store)
        }
    }
}

// MARK: - Borderless panel that can still take keyboard focus (Spotlight-style)
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - App lifecycle / window + hotkey coordination
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let store = PromptStore()

    private var statusItem: NSStatusItem?
    private var panel: FloatingPanel?
    private var libraryWindow: NSWindow?
    private var previousApp: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)          // menu-bar app, no Dock icon
        setupStatusItem()
        setupPanel()
        HotKeyManager.shared.register { [weak self] in self?.togglePanel() }
    }

    // Keep running when windows close (it's a menu-bar utility)
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: Status bar item
    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: "Prompts")

        let menu = NSMenu()
        let palette = NSMenuItem(title: "Quick Palette  (⌥Space)", action: #selector(togglePanel), keyEquivalent: "")
        let library = NSMenuItem(title: "Prompt Library…", action: #selector(openLibrary), keyEquivalent: "l")
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        [palette, library, settings].forEach { $0.target = self }
        menu.addItem(palette)
        menu.addItem(library)
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    // MARK: Floating quick palette
    private func setupPanel() {
        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 420),
            styleMask: [.borderless],
            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        self.panel = panel
    }

    private func paletteHostingView() -> NSView {
        let root = QuickPaletteView(
            onClose: { [weak self] in self?.hidePanel() },
            onDeliver: { [weak self] text in self?.deliver(text) }
        ).environmentObject(store)
        return NSHostingView(rootView: root)
    }

    @objc func togglePanel() {
        guard let panel else { return }
        panel.isVisible ? hidePanel() : showPanel()
    }

    func showPanel() {
        guard let panel else { return }
        // Remember who was in front so we can paste back into them
        if let front = NSWorkspace.shared.frontmostApplication,
           front.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = front
        }
        panel.contentView = paletteHostingView()   // fresh state every open
        center(panel)
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func hidePanel() {
        panel?.orderOut(nil)
        if let prev = previousApp, prev.bundleIdentifier != Bundle.main.bundleIdentifier {
            prev.activate()
        }
    }

    private func center(_ window: NSWindow) {
        guard let screen = NSScreen.main else { return }
        let sf = screen.visibleFrame
        let pf = window.frame
        window.setFrameOrigin(NSPoint(x: sf.midX - pf.width / 2,
                                      y: sf.midY - pf.height / 2 + 80))
    }

    /// Copy, dismiss, then optionally auto-paste into the previous app.
    func deliver(_ text: String) {
        PasteService.copy(text)
        hidePanel()
        let autoPaste = UserDefaults.standard.bool(forKey: "autoPaste")
        if autoPaste && PasteService.hasAccessibilityPermission {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                PasteService.pasteCmdV()
            }
        }
    }

    // Dismiss the palette when the user clicks away
    func windowDidResignKey(_ notification: Notification) {
        guard let w = notification.object as? NSWindow, w === panel, panel?.isVisible == true else { return }
        hidePanel()
    }

    // MARK: Library window
    @objc func openLibrary() {
        if libraryWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 920, height: 600),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered, defer: false)
            window.title = "Prompt Library"
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.center()
            window.contentView = NSHostingView(rootView: LibraryView().environmentObject(store))
            libraryWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        libraryWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        if #available(macOS 14, *) {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        } else {
            NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        }
    }
}

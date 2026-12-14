import SwiftUI
import Combine

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let coach = Coach()
    private let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable],
                                  backing: .buffered, defer: false)
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var observation: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let main = NSMenu()
        let appMenu = NSMenu()
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = appMenu
        appMenu.addItem(withTitle: "Show NanoShrimp", action: #selector(showWindow), keyEquivalent: "0").target = self
        appMenu.addItem(withTitle: "Stop Camera", action: #selector(stop), keyEquivalent: ".").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide NanoShrimp", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit NanoShrimp", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let windowMenu = NSMenu(title: "Window")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = windowMenu
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.miniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = main

        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        observation = coach.$mode.sink { [weak self] mode in
            let active = mode == .running || mode == .starting
            self?.status.button?.image = NSImage(systemSymbolName: active ? "video.fill" : "video.slash",
                                                 accessibilityDescription: "NanoShrimp")
            self?.status.button?.toolTip = active ? "NanoShrimp · Camera on" : "NanoShrimp · Camera off"
        }
        window.title = "NanoShrimp"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.delegate = self
        window.backgroundColor = NSColor(srgbRed: 243/255, green: 246/255, blue: 243/255, alpha: 1)
        window.appearance = NSAppearance(named: .aqua)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: Dashboard(coach: coach))
        window.contentView = host
        window.setContentSize(host.fittingSize)
        window.center()
        showWindow()

        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        for event in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                      NSWorkspace.sessionDidResignActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(stop),
                                                             name: event, object: nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        // Background tracking is only useful after the user has saved a position.
        if coach.monitor.reference == nil || coach.mode == .starting { coach.stop() }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: "Show NanoShrimp", action: #selector(showWindow), keyEquivalent: "").target = self
        if coach.active || coach.testing {
            menu.addItem(withTitle: "Stop Camera and Reminders", action: #selector(stop), keyEquivalent: "").target = self
        } else {
            menu.addItem(withTitle: "Start Camera", action: #selector(start), keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit NanoShrimp", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func screensChanged() { coach.renderReminder(refresh: true) }
    @objc private func stop() { coach.stop() }
    @objc private func start() { showWindow(); coach.start() }
    @objc private func showWindow() {
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) { coach.stop() }

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}

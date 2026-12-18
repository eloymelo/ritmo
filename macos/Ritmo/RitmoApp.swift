import AppKit
import SwiftUI

@main
struct RitmoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    // The main window is made by AppDelegate, so the menu bar item can reopen it after it's closed.
    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = Store()
    private var status: StatusController?
    private var window: NSWindow?
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = Lang.atLaunch
        Notifier.shared.setup()
        let status = StatusController(store: store)
        status.showWindow = { [weak self] in self?.showWindow() }
        self.status = status
        store.onTick = { [weak self] in self?.status?.update() }

        // Pick up changes made elsewhere (another Mac sharing the folder) when Ritmo comes to the front.
        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.store.reload() }
        }

        // Space starts, pauses or resumes, unless a text field or menu has the keyboard.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 49, event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty else { return event }
            let handled: Bool = MainActor.assumeIsolated {
                guard let self, !(NSApp.keyWindow?.firstResponder is NSText) else { return false }
                self.store.toggle()
                self.status?.update()
                return true
            }
            return handled ? nil : event
        }
        showWindow()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1020, height: 660),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            w.title = "Ritmo"
            w.isReleasedWhenClosed = false
            w.minSize = NSSize(width: 560, height: 600)
            w.contentView = NSHostingView(rootView: ContentView().environmentObject(store).environment(\.locale, Lang.locale))
            w.center()
            w.setFrameAutosaveName("RitmoMain")
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

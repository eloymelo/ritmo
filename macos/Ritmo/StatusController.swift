import AppKit

/// The menu bar item. Its text is updated on its own every second, separately from the menu,
/// so the menu keeps working while the seconds run (the limit the old web pilot had).
@MainActor
final class StatusController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let store: Store
    var showWindow: () -> Void = {}

    private let idleImage: NSImage? = {
        let image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Ritmo")
        image?.isTemplate = true
        return image
    }()

    private let runningImage: NSImage? = {
        let config = NSImage.SymbolConfiguration(paletteColors: [Theme.runningNS])
        let image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Ritmo, running")?.withSymbolConfiguration(config)
        image?.isTemplate = false
        return image
    }()

    private let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    private var lastText = "-"
    private var lastRunning: Bool?

    init(store: Store) {
        self.store = store
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        item.button?.imagePosition = .imageLeading
        update()
    }

    func update() {
        guard let button = item.button else { return }
        let t = store.timer
        let running = store.isRunning
        if lastRunning != running {
            button.image = running ? runningImage : idleImage
            lastRunning = running
        }
        // Idle: the icon alone. Running or paused: the icon and the time left.
        let text = t.phase == "idle" ? "" : (t.phase == "focus" || t.paused ? "" : L("Break") + " ") + Fmt.mmss(store.remainingMs)
        if text != lastText {
            button.attributedTitle = NSAttributedString(string: text.isEmpty ? "" : " " + text, attributes: [.font: font])
            button.imagePosition = text.isEmpty ? .imageOnly : .imageLeading
            button.toolTip = text.isEmpty ? "Ritmo · " + L("%@ of %@ today", Fmt.hm(store.todayMinutes), Fmt.hm(store.goalToday)) : nil
            lastText = text
        }
    }

    // Built fresh each time it opens, so it always matches the timer.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let t = store.timer
        func add(_ title: String, _ action: Selector, _ key: String = "") {
            let entry = NSMenuItem(title: title, action: action, keyEquivalent: key)
            entry.target = self
            menu.addItem(entry)
        }
        if t.phase == "idle" { add(L("Start focus"), #selector(startFocus)) }
        if t.phase != "idle" && !t.paused { add(L("Pause"), #selector(pause)) }
        if t.paused { add(L("Resume"), #selector(resume)) }
        if t.phase == "focus" { add(L("Stop and log"), #selector(stop)) }
        if t.phase == "short" || t.phase == "long" { add(L("Skip break"), #selector(skipBreak)) }
        menu.addItem(.separator())
        add(L("Show Ritmo"), #selector(show))
        menu.addItem(NSMenuItem(title: L("Quit Ritmo"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func startFocus() { store.start(); update() }
    @objc private func pause() { store.pause(); update() }
    @objc private func resume() { store.resume(); update() }
    @objc private func stop() { store.stop(); update() }
    @objc private func skipBreak() { store.skipBreak(); update() }
    @objc private func show() { showWindow() }
}

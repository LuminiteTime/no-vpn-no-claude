import AppKit

/// Menu-bar indicator. Read-only: it only displays what the root daemon publishes.
final class Tray: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let updates = UpdateChecker()
    private var shown: StatusView?
    private var shownUpdate: String?

    static func run() -> Never {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let tray = Tray()
        tray.refresh()
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in tray.refresh() }
        app.run()
        exit(0)
    }

    private func refresh() {
        let now = Date()
        updates.checkIfDue(now: now)
        let view = StatusView(Status.read(), now: now)
        let update = updates.newerVersion
        guard view != shown || update != shownUpdate else { return }
        shown = view
        shownUpdate = update
        item.button?.image = TrayIcon.image(symbol: view.badge, color: Tray.color(view.tone))
        item.button?.title = view.title + (update == nil ? "" : "↑")
        item.button?.toolTip = view.lines.joined(separator: "\n")
        item.menu = menu(for: view, update: update)
    }

    private static func color(_ tone: StatusView.Tone) -> NSColor {
        switch tone {
        case .allowed: return .systemGreen
        case .blocked: return .systemRed
        case .checking: return .systemBlue
        case .problem: return .systemOrange
        case .unknown: return .systemGray
        }
    }

    private func menu(for view: StatusView, update: String?) -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "No VPN — No Claude \(Updates.currentVersion)", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        view.lines.forEach { menu.addItem(withTitle: $0, action: nil, keyEquivalent: "") }
        if let update {
            menu.addItem(.separator())
            menu.addItem(withTitle: "Update to \(update)…", action: #selector(openReleasePage), keyEquivalent: "").target = self
        }
        return menu
    }

    @objc private func openReleasePage() {
        NSWorkspace.shared.open(Updates.latestRelease)
    }
}

import AppKit

/// Toggles sleep prevention on every Dock click and shows the state as the Dock icon color.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private enum Status {
        case on, off, pending
        case error(String)

        var iconName: String {
            switch self {
            case .on: return "icon-nosleep-on"
            case .off: return "icon-nosleep-off"
            case .pending: return "icon-nosleep-pending"
            case .error: return "icon-nosleep-error"
            }
        }

        var description: String {
            switch self {
            case .on: return "Sleep prevention: ON"
            case .off: return "Sleep prevention: OFF"
            case .pending: return "Sleep prevention: updating…"
            case let .error(message): return "Error: \(message)"
            }
        }
    }

    /// Set to `false` (`defaults write <bundle id> ToggleOnLaunch -bool false`)
    /// to only show the current state on launch, e.g. when started as a login item.
    private static let toggleOnLaunchKey = "ToggleOnLaunch"
    /// Picks up changes made outside the app, such as `pmset` run from a terminal.
    private static let refreshInterval: TimeInterval = 10

    private let sleepPrevention = SleepPrevention()
    private var isBusy = false
    private var status: Status = .pending {
        didSet { NSApp.applicationIconImage = NSImage(named: status.iconName) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: [Self.toggleOnLaunchKey: true])
        status = .pending

        if UserDefaults.standard.bool(forKey: Self.toggleOnLaunchKey) {
            toggle()
        } else {
            refresh()
        }

        Timer.scheduledTimer(withTimeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    /// Called when the Dock icon of the already running app is clicked.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        toggle()
        return false
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        let item = NSMenuItem(title: status.description, action: nil, keyEquivalent: "")
        item.isEnabled = false
        menu.addItem(item)
        return menu
    }

    private func toggle() {
        perform(userInitiated: true) { service in
            try service.setEnabled(!(try service.isEnabled()))
        }
    }

    private func refresh() {
        perform(userInitiated: false) { _ in }
    }

    /// Runs `action` off the main thread, then reads the actual setting back so the icon
    /// always reflects the system state rather than what we asked for.
    private func perform(
        userInitiated: Bool,
        _ action: @escaping @Sendable (SleepPrevention) throws -> Void
    ) {
        guard !isBusy else { return }
        isBusy = true
        if userInitiated { status = .pending }

        let service = sleepPrevention
        Task.detached {
            let result = Result { () throws -> Bool in
                try action(service)
                return try service.isEnabled()
            }
            await self.finish(result, userInitiated: userInitiated)
        }
    }

    private func finish(_ result: Result<Bool, Error>, userInitiated: Bool) {
        isBusy = false
        switch result {
        case let .success(enabled):
            status = enabled ? .on : .off
        case let .failure(error):
            status = .error(error.localizedDescription)
            if userInitiated { presentError(error) }
        }
    }

    private func presentError(_ error: Error) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Could not change the sleep setting"
        alert.informativeText = """
            \(error.localizedDescription)

            If this is the first run, install the sudoers rule with scripts/install.sh.
            """
        alert.runModal()
    }
}

import AppKit
import ToggleSleepCore

/// Toggles sleep prevention on every Dock click, shows the state as the Dock icon color,
/// and keeps enforcing the timer and the safeguards while the app runs.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private enum Status {
        case on(until: Date?)
        case off, pending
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
            case let .on(until: deadline?):
                return L10n.statusOnUntil.format(
                    TimeText.clock(deadline), TimeText.remaining(deadline.timeIntervalSinceNow))
            case .on: return L10n.statusOn.text
            case .off: return L10n.statusOff.text
            case .pending: return L10n.statusPending.text
            case let .error(message): return L10n.statusError.format(message)
            }
        }

        /// Time left on the timer, shown on the Dock icon.
        var badge: String? {
            guard case let .on(until: deadline?) = self else { return nil }
            return TimeText.badge(deadline.timeIntervalSinceNow)
        }
    }

    private typealias Outcome = (state: SleepState, autoOff: AutoOffReason?)

    /// How often the state is read back. This picks up changes made outside the app
    /// (`pmset` in a terminal, the `togglesleep` command) and is what enforces the timer
    /// and the safeguards, so they act within this many seconds.
    private static let refreshInterval: TimeInterval = 10

    private let settings = Settings(defaults: .standard)
    private lazy var controller = SleepController(settings: settings)
    private let notifier = Notifier()
    private var isBusy = false
    /// Shown in the Dock menu until sleep prevention is on again.
    private var lastAutoOff: (date: Date, reason: AutoOffReason)?
    private var status: Status = .pending {
        didSet {
            NSApp.applicationIconImage = NSImage(named: status.iconName)
            NSApp.dockTile.badgeLabel = status.badge
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        notifier.activate()
        status = .pending

        if settings.togglesOnLaunch {
            toggle()
        } else {
            refresh()
        }

        let timer = Timer(timeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        // .common, so that an open alert does not stop the safeguards.
        RunLoop.main.add(timer, forMode: .common)
    }

    /// Called when the Dock icon of the already running app is clicked.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        toggle()
        return false
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        var headlines = [status.description]
        if let lastAutoOff {
            headlines.append(L10n.autoOffSummary.format(
                TimeText.clock(lastAutoOff.date), lastAutoOff.reason.localizedText))
        }
        return DockMenu(headlines: headlines, settings: settings, target: self).make()
    }

    // MARK: - Dock menu actions

    /// A timer preset passes its duration as the item's `representedObject`.
    @objc func turnOn(_ sender: NSMenuItem) {
        let duration = sender.representedObject as? TimeInterval
        perform(userInitiated: true) { (try $0.turnOn(for: duration), nil) }
    }

    @objc func turnOff(_ sender: NSMenuItem) {
        perform(userInitiated: true) { (try $0.turnOff(), nil) }
    }

    @objc func setBatteryLimit(_ sender: NSMenuItem) {
        settings.safeguards.batteryLimit = sender.representedObject as? Int
        refresh()
    }

    @objc func toggleOverheatingSafeguard(_ sender: NSMenuItem) {
        settings.safeguards.turnsOffWhenOverheating.toggle()
        refresh()
    }

    @objc func toggleTogglesOnLaunch(_ sender: NSMenuItem) {
        settings.togglesOnLaunch.toggle()
    }

    @objc func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        do {
            try LoginItem.setEnabled(!LoginItem.isEnabled)
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @objc func showAbout(_ sender: NSMenuItem) {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    // MARK: - Changing and reading the state

    private func toggle() {
        perform(userInitiated: true) { (try $0.toggle(), nil) }
    }

    private func refresh() {
        perform(userInitiated: false) { try $0.enforce() }
    }

    /// Runs `action` off the main thread: it starts `pmset` and waits for it.
    private func perform(
        userInitiated: Bool,
        _ action: @escaping @Sendable (SleepController) throws -> Outcome
    ) {
        guard !isBusy else { return }
        isBusy = true
        if userInitiated { status = .pending }

        let controller = controller
        Task.detached {
            let result = Result { try action(controller) }
            await self.finish(result, userInitiated: userInitiated)
        }
    }

    private func finish(_ result: Result<Outcome, Error>, userInitiated: Bool) {
        isBusy = false
        switch result {
        case let .success(outcome):
            show(outcome)
        case let .failure(blocked as SleepController.Blocked):
            // Nothing was changed. Read the state first: the alert below blocks until dismissed.
            refresh()
            presentAlert(
                title: L10n.alertBlockedTitle.text,
                text: blocked.reason.localizedText,
                hint: L10n.alertBlockedHint.text
            )
        case let .failure(error):
            status = .error(error.localizedDescription)
            if userInitiated {
                presentAlert(
                    title: L10n.alertFailedTitle.text,
                    text: error.localizedDescription,
                    hint: L10n.alertFailedHint.text
                )
            }
        }
    }

    private func show(_ outcome: Outcome) {
        if let reason = outcome.autoOff {
            lastAutoOff = (Date(), reason)
            notifier.post(title: L10n.autoOffTitle.text, body: reason.localizedText)
        }
        switch outcome.state {
        case .off:
            status = .off
        case let .on(until: deadline):
            lastAutoOff = nil
            status = .on(until: deadline)
        }
    }

    private func presentAlert(title: String, text: String, hint: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = "\(text)\n\n\(hint)"
        alert.runModal()
    }
}

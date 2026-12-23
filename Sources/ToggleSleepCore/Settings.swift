import Foundation

/// Preferences, plus the running timer. Stored in the app's preferences domain so the app
/// and the command-line tool see the same values, and so a timer survives an app restart.
///
/// `@unchecked Sendable`: the only state is a `UserDefaults`, which is thread-safe.
public struct Settings: @unchecked Sendable {
    private enum Key {
        static let togglesOnLaunch = "ToggleOnLaunch"
        static let batteryLimit = "AutoOffBatteryLimit"
        static let turnsOffWhenOverheating = "AutoOffWhenOverheating"
        static let deadline = "AutoOffDeadline"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.togglesOnLaunch: true,
            Key.batteryLimit: 20,
            Key.turnsOffWhenOverheating: true,
        ])
    }

    /// `false` makes a launch only show the current state, e.g. when started as a login item.
    public var togglesOnLaunch: Bool {
        get { defaults.bool(forKey: Key.togglesOnLaunch) }
        nonmutating set { defaults.set(newValue, forKey: Key.togglesOnLaunch) }
    }

    public var safeguards: Safeguards {
        get {
            // Stored as 0 for "never" so that `defaults write ... -int 0` works as expected.
            let limit = defaults.integer(forKey: Key.batteryLimit)
            return Safeguards(
                batteryLimit: limit > 0 ? limit : nil,
                turnsOffWhenOverheating: defaults.bool(forKey: Key.turnsOffWhenOverheating)
            )
        }
        nonmutating set {
            defaults.set(newValue.batteryLimit ?? 0, forKey: Key.batteryLimit)
            defaults.set(newValue.turnsOffWhenOverheating, forKey: Key.turnsOffWhenOverheating)
        }
    }

    /// When the running timer turns sleep prevention off. `nil`: no timer.
    public var deadline: Date? {
        get { defaults.object(forKey: Key.deadline) as? Date }
        nonmutating set {
            // Read first: this is cleared on every refresh while off, usually to no effect.
            guard newValue != deadline else { return }
            defaults.set(newValue, forKey: Key.deadline)
        }
    }
}

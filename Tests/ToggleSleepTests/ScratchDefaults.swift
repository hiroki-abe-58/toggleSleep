import Foundation

/// A preferences domain that lives as long as one test, so tests never touch the real one.
final class ScratchDefaults {
    private let name = "ToggleSleepTests.\(UUID().uuidString)"
    let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: name)!
    }

    deinit {
        defaults.removePersistentDomain(forName: name)
    }
}

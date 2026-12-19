import Foundation

public enum SleepState: Equatable, Sendable {
    case off
    /// `until` is when the timer turns it off again. `nil`: until further notice.
    case on(until: Date?)
}

/// The rules around the switch: timers and safeguards. Used by the app and by the
/// command-line tool, so both behave the same.
///
/// Every method reads the setting back after changing it, so the result is what the system
/// reports rather than what was asked for.
public struct SleepController: Sendable {
    /// Turning on was refused: a safeguard would turn it straight off again.
    public struct Blocked: Error, Equatable {
        public let reason: AutoOffReason
    }

    private let setting: any SleepSetting
    private let settings: Settings
    private let conditions: @Sendable () -> SystemConditions
    private let now: @Sendable () -> Date

    public init(
        setting: any SleepSetting = SleepPrevention(),
        settings: Settings,
        conditions: @escaping @Sendable () -> SystemConditions = { .current() },
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.setting = setting
        self.settings = settings
        self.conditions = conditions
        self.now = now
    }

    /// The current state. Changes nothing.
    public func state() throws -> SleepState {
        try setting.isEnabled() ? .on(until: settings.deadline) : .off
    }

    /// - Parameter duration: turn off again after this long. `nil`: stay on.
    public func turnOn(for duration: TimeInterval? = nil) throws -> SleepState {
        if let reason = settings.safeguards.violation(in: conditions()) {
            throw Blocked(reason: reason)
        }
        try setting.setEnabled(true)
        // Only after enabling: `enforce()` in another process drops the deadline while off.
        settings.deadline = duration.map { now().addingTimeInterval($0) }
        return try state()
    }

    public func turnOff() throws -> SleepState {
        try setting.setEnabled(false)
        settings.deadline = nil
        return try state()
    }

    public func toggle() throws -> SleepState {
        try setting.isEnabled() ? turnOff() : turnOn()
    }

    /// Turns sleep prevention off if its timer has run out or a safeguard is violated.
    /// Call this regularly while it may be on.
    ///
    /// - Returns: the resulting state and, if this call turned it off, the reason.
    public func enforce() throws -> (state: SleepState, autoOff: AutoOffReason?) {
        guard try setting.isEnabled() else {
            // Turned off elsewhere, e.g. `pmset` in a terminal: the timer no longer applies.
            settings.deadline = nil
            return (.off, nil)
        }
        guard let reason = autoOffReason() else {
            return (.on(until: settings.deadline), nil)
        }
        return (try turnOff(), reason)
    }

    private func autoOffReason() -> AutoOffReason? {
        if let deadline = settings.deadline, now() >= deadline {
            return .timerExpired
        }
        return settings.safeguards.violation(in: conditions())
    }
}

import Foundation
import ToggleSleepCore

/// Carries out a `Command`.
@MainActor
struct Tool {
    enum Failure: LocalizedError {
        case preferencesUnavailable
        case timerNeedsApp

        var errorDescription: String? {
            switch self {
            case .preferencesUnavailable:
                return "cannot open the preferences of \(AppInfo.bundleIdentifier)"
            case .timerNeedsApp:
                return "ToggleSleep.app could not be started, and --for needs it to turn off again"
            }
        }
    }

    private let controller: SleepController

    init() throws {
        // The app's preferences domain: this is how the app learns about a timer set here.
        guard let defaults = UserDefaults(suiteName: AppInfo.bundleIdentifier) else {
            throw Failure.preferencesUnavailable
        }
        controller = SleepController(settings: Settings(defaults: defaults))
    }

    /// - Returns: the exit status.
    func execute(_ command: Command) async throws -> Int32 {
        switch command {
        case .help:
            print(Command.usage)
        case .status:
            print(Self.describe(try controller.state()))
        case .off:
            print(Self.describe(try controller.turnOff()))
        case let .on(duration):
            print(Self.describe(try await turnOn(for: duration)))
        case .toggle:
            let isOn = try controller.state() != .off
            print(Self.describe(isOn ? try controller.turnOff() : try await turnOn(for: nil)))
        case let .run(command):
            return try await run(command)
        }
        return EXIT_SUCCESS
    }

    /// Turns sleep prevention on, with ToggleSleep.app watching over it.
    private func turnOn(for duration: TimeInterval?) async throws -> SleepState {
        if await !AppLauncher.ensureRunning() {
            // Without the app nothing would end the timer: refuse rather than stay on for good.
            guard duration == nil else { throw Failure.timerNeedsApp }
            printError("ToggleSleep.app is not running: the low battery and overheating safeguards are off")
        }
        return try controller.turnOn(for: duration)
    }

    /// Keeps the Mac awake while `command` runs, then puts the setting back as it was.
    private func run(_ command: [String]) async throws -> Int32 {
        let wasOff = try controller.state() == .off
        if wasOff { _ = try await turnOn(for: nil) }

        let result = Result { try ChildProcess.run(command) }
        if wasOff { _ = try controller.turnOff() }
        return try result.get()
    }

    static func describe(_ state: SleepState) -> String {
        switch state {
        case .off: return "off"
        case .on(until: nil): return "on"
        case let .on(until: deadline?):
            return "on until \(deadline.formatted(date: .omitted, time: .shortened))"
        }
    }

    nonisolated static func describe(_ reason: AutoOffReason) -> String {
        switch reason {
        case .timerExpired: return "the timer ran out"
        case let .lowBattery(percent, limit): return "the battery is at \(percent)% (limit: \(limit)%)"
        case .overheating: return "the Mac is running hot"
        }
    }
}

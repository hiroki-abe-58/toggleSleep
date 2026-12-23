import Foundation
import Testing
@testable import ToggleSleepCore

/// Stands in for `pmset`.
private final class FakeSetting: SleepSetting, @unchecked Sendable {
    var enabled = false

    func isEnabled() -> Bool { enabled }
    func setEnabled(_ enabled: Bool) { self.enabled = enabled }
}

struct SleepControllerTests {
    private static let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private static let calm = SystemConditions(batteryPercent: nil, isOverheating: false)

    private let scratch = ScratchDefaults()
    private let setting = FakeSetting()

    private var settings: Settings { Settings(defaults: scratch.defaults) }

    private func controller(
        _ conditions: SystemConditions = calm,
        after elapsed: TimeInterval = 0
    ) -> SleepController {
        SleepController(
            setting: setting,
            settings: settings,
            conditions: { conditions },
            now: { Self.start.addingTimeInterval(elapsed) }
        )
    }

    @Test func turnsOnUntilFurtherNotice() throws {
        #expect(try controller().turnOn() == .on(until: nil))
        #expect(setting.enabled)
    }

    @Test func turnsOnWithATimer() throws {
        let state = try controller().turnOn(for: 3600)
        #expect(state == .on(until: Self.start.addingTimeInterval(3600)))
    }

    @Test func turningOnAgainDropsTheTimer() throws {
        _ = try controller().turnOn(for: 3600)
        #expect(try controller().turnOn() == .on(until: nil))
    }

    @Test func refusesToTurnOnWhenASafeguardWouldTurnItOff() {
        let lowBattery = SystemConditions(batteryPercent: 15, isOverheating: false)
        #expect(throws: SleepController.Blocked(reason: .lowBattery(percent: 15, limit: 20))) {
            try controller(lowBattery).turnOn()
        }
        #expect(!setting.enabled)
    }

    @Test func turnsOffAndDropsTheTimer() throws {
        _ = try controller().turnOn(for: 3600)
        #expect(try controller().turnOff() == .off)
        #expect(!setting.enabled)
        #expect(settings.deadline == nil)
    }

    @Test func togglesBothWays() throws {
        #expect(try controller().toggle() == .on(until: nil))
        #expect(try controller().toggle() == .off)
    }

    @Test func leavesItOnWhileTheTimerRuns() throws {
        let on = try controller().turnOn(for: 3600)
        let outcome = try controller(after: 3599).enforce()
        #expect(outcome.state == on)
        #expect(outcome.autoOff == nil)
    }

    @Test func turnsOffWhenTheTimerRunsOut() throws {
        _ = try controller().turnOn(for: 3600)
        let outcome = try controller(after: 3600).enforce()
        #expect(outcome.state == .off)
        #expect(outcome.autoOff == .timerExpired)
        #expect(!setting.enabled)
        #expect(settings.deadline == nil)
    }

    @Test func turnsOffWhenTheBatteryRunsLow() throws {
        _ = try controller().turnOn()
        let outcome = try controller(SystemConditions(batteryPercent: 20, isOverheating: false)).enforce()
        #expect(outcome.state == .off)
        #expect(outcome.autoOff == .lowBattery(percent: 20, limit: 20))
    }

    @Test func turnsOffWhenOverheating() throws {
        _ = try controller().turnOn()
        let outcome = try controller(SystemConditions(batteryPercent: nil, isOverheating: true)).enforce()
        #expect(outcome.state == .off)
        #expect(outcome.autoOff == .overheating)
    }

    @Test func ignoresConditionsWhoseSafeguardIsDisabled() throws {
        settings.safeguards = Safeguards(batteryLimit: nil, turnsOffWhenOverheating: false)
        _ = try controller().turnOn()
        let outcome = try controller(SystemConditions(batteryPercent: 1, isOverheating: true)).enforce()
        #expect(outcome.state == .on(until: nil))
        #expect(outcome.autoOff == nil)
    }

    @Test func dropsTheTimerWhenTurnedOffElsewhere() throws {
        _ = try controller().turnOn(for: 3600)
        setting.enabled = false  // e.g. `pmset -a disablesleep 0` in a terminal

        let outcome = try controller().enforce()
        #expect(outcome.state == .off)
        #expect(outcome.autoOff == nil)

        setting.enabled = true
        #expect(try controller().state() == .on(until: nil))
    }

    @Test func readingTheStateChangesNothing() throws {
        let on = try controller().turnOn(for: 3600)
        #expect(try controller(after: 7200).state() == on)
        #expect(setting.enabled)
    }
}

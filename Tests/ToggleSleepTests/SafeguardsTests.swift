import Testing
@testable import ToggleSleepCore

struct SafeguardsTests {
    private let all = Safeguards(batteryLimit: 20, turnsOffWhenOverheating: true)

    @Test func allowsACoolMacOnACPower() {
        #expect(all.violation(in: SystemConditions(batteryPercent: nil, isOverheating: false)) == nil)
    }

    @Test(arguments: [(21, false), (20, true), (5, true)])
    func tripsAtOrBelowTheBatteryLimit(percent: Int, trips: Bool) {
        let violation = all.violation(in: SystemConditions(batteryPercent: percent, isOverheating: false))
        #expect(violation == (trips ? .lowBattery(percent: percent, limit: 20) : nil))
    }

    @Test func tripsWhenOverheating() {
        #expect(all.violation(in: SystemConditions(batteryPercent: nil, isOverheating: true)) == .overheating)
    }

    @Test func disabledSafeguardsNeverTrip() {
        let none = Safeguards(batteryLimit: nil, turnsOffWhenOverheating: false)
        #expect(none.violation(in: SystemConditions(batteryPercent: 1, isOverheating: true)) == nil)
    }
}

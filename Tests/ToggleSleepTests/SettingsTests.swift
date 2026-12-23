import Foundation
import Testing
@testable import ToggleSleepCore

struct SettingsTests {
    private let scratch = ScratchDefaults()

    private var settings: Settings { Settings(defaults: scratch.defaults) }

    @Test func startsWithTheSafeguardsOn() {
        #expect(settings.togglesOnLaunch)
        #expect(settings.safeguards == Safeguards(batteryLimit: 20, turnsOffWhenOverheating: true))
        #expect(settings.deadline == nil)
    }

    @Test func remembersChanges() {
        let deadline = Date(timeIntervalSinceReferenceDate: 800_000_000)
        settings.togglesOnLaunch = false
        settings.safeguards = Safeguards(batteryLimit: nil, turnsOffWhenOverheating: false)
        settings.deadline = deadline

        #expect(!settings.togglesOnLaunch)
        #expect(settings.safeguards == Safeguards(batteryLimit: nil, turnsOffWhenOverheating: false))
        #expect(settings.deadline == deadline)
    }

    @Test func infoPlistDeclaresTheSharedPreferencesDomain() throws {
        let plist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Info.plist")
        let info = try #require(NSDictionary(contentsOf: plist))
        #expect(info["CFBundleIdentifier"] as? String == AppInfo.bundleIdentifier)
    }
}

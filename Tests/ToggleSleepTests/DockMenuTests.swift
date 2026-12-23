import AppKit
import Testing
@testable import ToggleSleep
@testable import ToggleSleepCore

@MainActor
struct DockMenuTests {
    private let scratch = ScratchDefaults()
    private let target = AppDelegate()

    private var settings: Settings { Settings(defaults: scratch.defaults) }

    private func menu(headlines: [String] = ["state"]) -> NSMenu {
        DockMenu(headlines: headlines, settings: settings, target: target).make()
    }

    @Test func startsWithTheHeadlinesAsPlainText() {
        let items = menu(headlines: ["state", "reason"]).items.prefix(3)
        #expect(items.map(\.title) == ["state", "reason", ""])
        #expect(items.allSatisfy { $0.action == nil })
    }

    @Test func offersTheTimerPresets() throws {
        let presets = try #require(menu().item(withTitle: L10n.menuTurnOnFor.text)?.submenu)
        #expect(presets.items.map { $0.representedObject as? TimeInterval } == [1800, 3600, 7200, 14400, 28800])
        #expect(presets.items.allSatisfy { $0.action == #selector(AppDelegate.turnOn(_:)) })
    }

    @Test func checksTheCurrentSettings() throws {
        settings.safeguards = Safeguards(batteryLimit: 30, turnsOffWhenOverheating: false)
        settings.togglesOnLaunch = false

        let menu = menu()
        let limits = try #require(menu.item(withTitle: L10n.menuBatteryLimit.text)?.submenu)
        #expect(limits.items.filter { $0.state == .on }.map(\.title) == ["30%"])
        #expect(menu.item(withTitle: L10n.menuOverheating.text)?.state == .off)
        #expect(menu.item(withTitle: L10n.menuToggleOnLaunch.text)?.state == .off)
    }

    @Test func checksNeverWhenTheBatteryLimitIsOff() throws {
        settings.safeguards.batteryLimit = nil

        let limits = try #require(menu().item(withTitle: L10n.menuBatteryLimit.text)?.submenu)
        #expect(limits.items.filter { $0.state == .on }.map(\.title) == [L10n.menuBatteryLimitNever.text])
    }

    @Test func everyActionIsImplementedByTheTarget() {
        // Items that open a submenu carry an action of AppKit's own, and no target.
        let items = menu().items.flatMap { [$0] + ($0.submenu?.items ?? []) }.filter { $0.target === target }
        #expect(!items.isEmpty)
        for action in items.compactMap(\.action) {
            #expect(target.responds(to: action), "\(action)")
        }
    }
}

import Foundation
import ToggleSleepCore

/// User-facing text. The raw value is the key in Resources/<language>.lproj/Localizable.strings;
/// the tests check that every language has every key.
enum L10n: String, CaseIterable {
    case statusOn = "status.on"
    case statusOnUntil = "status.onUntil"
    case statusOff = "status.off"
    case statusPending = "status.pending"
    case statusError = "status.error"

    case autoOffTitle = "autoOff.title"
    case autoOffSummary = "autoOff.summary"
    case reasonTimer = "reason.timer"
    case reasonBattery = "reason.battery"
    case reasonOverheating = "reason.overheating"

    case menuTurnOn = "menu.turnOn"
    case menuTurnOnFor = "menu.turnOnFor"
    case menuTurnOff = "menu.turnOff"
    case menuBatteryLimit = "menu.batteryLimit"
    case menuBatteryLimitNever = "menu.batteryLimit.never"
    case menuOverheating = "menu.overheating"
    case menuToggleOnLaunch = "menu.toggleOnLaunch"
    case menuLaunchAtLogin = "menu.launchAtLogin"
    case menuAbout = "menu.about"

    case alertFailedTitle = "alert.failed.title"
    case alertFailedHint = "alert.failed.hint"
    case alertBlockedTitle = "alert.blocked.title"
    case alertBlockedHint = "alert.blocked.hint"

    var text: String {
        NSLocalizedString(rawValue, comment: "")
    }

    func format(_ arguments: CVarArg...) -> String {
        String(format: text, locale: .current, arguments: arguments)
    }
}

extension AutoOffReason {
    /// A full sentence, for alerts, notifications and the Dock menu.
    var localizedText: String {
        switch self {
        case .timerExpired: return L10n.reasonTimer.text
        case let .lowBattery(percent, limit): return L10n.reasonBattery.format(percent, limit)
        case .overheating: return L10n.reasonOverheating.text
        }
    }
}

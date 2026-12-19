import ServiceManagement

/// Starts ToggleSleep at login. Needs macOS 13: earlier systems have no API for an app
/// without a helper bundle, and the Login Items list in System Settings does the same job.
enum LoginItem {
    static var isSupported: Bool {
        if #available(macOS 13.0, *) { true } else { false }
    }

    static var isEnabled: Bool {
        if #available(macOS 13.0, *) { SMAppService.mainApp.status == .enabled } else { false }
    }

    static func setEnabled(_ enabled: Bool) throws {
        guard #available(macOS 13.0, *) else { return }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}

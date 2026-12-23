import AppKit
import ToggleSleepCore

/// The Dock icon's right-click menu. The system appends Options, Hide and Quit below it.
@MainActor
struct DockMenu {
    private static let timerPresets: [TimeInterval] = [30 * 60, 3600, 2 * 3600, 4 * 3600, 8 * 3600]
    private static let batteryLimits = [10, 20, 30, 50]

    /// Informational lines shown at the top, e.g. the current state.
    let headlines: [String]
    let settings: Settings
    /// Receives the items' actions.
    let target: AppDelegate

    func make() -> NSMenu {
        let menu = NSMenu()
        for headline in headlines {
            let item = NSMenuItem(title: headline, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }

        menu.addItem(.separator())
        menu.addItem(item(L10n.menuTurnOn.text, #selector(AppDelegate.turnOn(_:))))
        menu.addItem(submenu(L10n.menuTurnOnFor.text, Self.timerPresets.map { duration in
            item(TimeText.duration(duration), #selector(AppDelegate.turnOn(_:)), value: duration)
        }))
        menu.addItem(item(L10n.menuTurnOff.text, #selector(AppDelegate.turnOff(_:))))

        let safeguards = settings.safeguards
        menu.addItem(.separator())
        menu.addItem(submenu(L10n.menuBatteryLimit.text, ([nil] + Self.batteryLimits).map { limit in
            item(
                limit.map { "\($0)%" } ?? L10n.menuBatteryLimitNever.text,
                #selector(AppDelegate.setBatteryLimit(_:)),
                value: limit,
                isOn: safeguards.batteryLimit == limit
            )
        }))
        menu.addItem(item(
            L10n.menuOverheating.text,
            #selector(AppDelegate.toggleOverheatingSafeguard(_:)),
            isOn: safeguards.turnsOffWhenOverheating
        ))

        menu.addItem(.separator())
        menu.addItem(item(
            L10n.menuToggleOnLaunch.text,
            #selector(AppDelegate.toggleTogglesOnLaunch(_:)),
            isOn: settings.togglesOnLaunch
        ))
        if LoginItem.isSupported {
            menu.addItem(item(
                L10n.menuLaunchAtLogin.text,
                #selector(AppDelegate.toggleLaunchAtLogin(_:)),
                isOn: LoginItem.isEnabled
            ))
        }

        menu.addItem(.separator())
        menu.addItem(item(L10n.menuAbout.text, #selector(AppDelegate.showAbout(_:))))
        return menu
    }

    /// - Parameter value: handed to the action as the item's `representedObject`.
    private func item(_ title: String, _ action: Selector, value: Any? = nil, isOn: Bool = false) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = target
        item.representedObject = value
        item.state = isOn ? .on : .off
        return item
    }

    private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        parent.submenu = NSMenu()
        items.forEach { parent.submenu?.addItem($0) }
        return parent
    }
}

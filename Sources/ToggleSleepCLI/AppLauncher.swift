import AppKit
import ToggleSleepCore

/// The timer and the safeguards are enforced by ToggleSleep.app, not by this short-lived
/// process, so turning sleep prevention on from here needs the app to be running.
enum AppLauncher {
    /// Starts the app in the background unless it is already running.
    ///
    /// - Returns: `false` if it is not running and could not be started.
    static func ensureRunning() async -> Bool {
        let identifier = AppInfo.bundleIdentifier
        if !NSRunningApplication.runningApplications(withBundleIdentifier: identifier).isEmpty {
            return true
        }
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: identifier) else {
            return false
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        // A plain launch toggles the setting. This one must only watch it.
        configuration.arguments = ["-ToggleOnLaunch", "NO"]
        // The completion handler spelled out: with `try await` the compiler may instead pick
        // the variant that returns at once, and that looks like a successful launch.
        return await withCheckedContinuation { continuation in
            NSWorkspace.shared.openApplication(at: app, configuration: configuration) { running, _ in
                continuation.resume(returning: running != nil)
            }
        }
    }
}

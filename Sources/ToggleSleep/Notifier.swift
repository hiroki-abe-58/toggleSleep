import UserNotifications

/// Posts notifications, so that someone who was away finds out why sleep prevention is off.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    /// Looked up on use: it only exists for a process that runs from an app bundle.
    private var center: UNUserNotificationCenter { .current() }

    /// Asks for permission on the first run. Without it `post` does nothing; the Dock menu
    /// shows the same information.
    func activate() {
        center.delegate = self
        Task { _ = try? await center.requestAuthorization(options: [.alert]) }
    }

    func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    /// Without this the system drops notifications while ToggleSleep is the frontmost app,
    /// which it is right after a click on its Dock icon.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }
}

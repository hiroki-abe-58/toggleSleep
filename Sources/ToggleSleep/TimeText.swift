import Foundation

/// How times are written in the Dock badge and menu.
enum TimeText {
    /// `hours:minutes` for the Dock badge, e.g. "1:05".
    static func badge(_ remaining: TimeInterval) -> String {
        let minutes = wholeMinutes(remaining)
        return String(format: "%d:%02d", minutes / 60, minutes % 60)
    }

    /// e.g. "1h 5m", in the user's language.
    static func remaining(_ remaining: TimeInterval) -> String {
        spelledOut(TimeInterval(wholeMinutes(remaining) * 60), style: .abbreviated)
    }

    /// e.g. "30 minutes", in the user's language.
    static func duration(_ duration: TimeInterval) -> String {
        spelledOut(duration, style: .full)
    }

    /// e.g. "15:30", in the user's format.
    static func clock(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// Rounded up, so a fresh two-hour timer reads 2:00 rather than 1:59.
    private static func wholeMinutes(_ interval: TimeInterval) -> Int {
        Int((max(interval, 0) / 60).rounded(.up))
    }

    private static func spelledOut(
        _ interval: TimeInterval,
        style: DateComponentsFormatter.UnitsStyle
    ) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = style
        return formatter.string(from: interval) ?? ""
    }
}

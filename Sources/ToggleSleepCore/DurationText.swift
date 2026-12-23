import Foundation

/// Durations as typed on the command line: `45m`, `2h`, `1h30m`, `90s`.
public enum DurationText {
    private static let secondsPerUnit: [Character: TimeInterval] = ["h": 3600, "m": 60, "s": 1]

    /// `nil` unless `text` is one or more `<number><h|m|s>` parts adding up to more than zero.
    public static func parse(_ text: String) -> TimeInterval? {
        var total: TimeInterval = 0
        var digits = ""
        for character in text.lowercased() {
            if ("0"..."9").contains(character) {
                digits.append(character)
            } else if let seconds = secondsPerUnit[character], let count = TimeInterval(digits) {
                total += count * seconds
                digits = ""
            } else {
                return nil
            }
        }
        // Leftover digits mean a number without a unit, e.g. "90".
        guard digits.isEmpty, total > 0 else { return nil }
        return total
    }
}

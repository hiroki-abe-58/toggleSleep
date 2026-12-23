import Foundation
import Testing
@testable import ToggleSleepCore

struct DurationTextTests {
    @Test(arguments: [("45m", 2700.0), ("2h", 7200), ("1h30m", 5400), ("90s", 90), ("2H", 7200), ("1h1m1s", 3661)])
    func parses(text: String, seconds: TimeInterval) {
        #expect(DurationText.parse(text) == seconds)
    }

    @Test(arguments: ["", "90", "h", "2x", "0m", "-1h", "1.5h", "1h 30m", "soon"])
    func rejects(text: String) {
        #expect(DurationText.parse(text) == nil)
    }
}

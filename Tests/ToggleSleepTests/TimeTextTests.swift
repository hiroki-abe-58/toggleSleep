import Foundation
import Testing
@testable import ToggleSleep

struct TimeTextTests {
    @Test(arguments: [(7200.0, "2:00"), (7199, "2:00"), (3900, "1:05"), (30, "0:01"), (0, "0:00"), (-5, "0:00")])
    func badgeShowsHoursAndMinutesRoundedUp(remaining: TimeInterval, badge: String) {
        #expect(TimeText.badge(remaining) == badge)
    }
}

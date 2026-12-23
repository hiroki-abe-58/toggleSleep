import Testing
@testable import ToggleSleepCore

struct SleepPreventionTests {
    /// Shortened output of `pmset -g` on macOS 15.
    private func pmsetOutput(sleepDisabled: String) -> String {
        """
        System-wide power settings:
         SleepDisabled\t\t\(sleepDisabled)
        Currently in use:
         standby              1
         sleep                1 (sleep prevented by caffeinate)
         displaysleep         10
        """
    }

    @Test func readsOnAndOff() throws {
        #expect(try SleepPrevention.parseSleepDisabled(in: pmsetOutput(sleepDisabled: "1")))
        #expect(try !SleepPrevention.parseSleepDisabled(in: pmsetOutput(sleepDisabled: "0")))
    }

    @Test(arguments: ["", "Currently in use:\n sleep 1\n", " SleepDisabled\t\tmaybe\n", " SleepDisabled\n"])
    func rejectsOutputWithoutAUsableValue(output: String) {
        #expect(throws: SleepPrevention.Failure.settingNotFound) {
            try SleepPrevention.parseSleepDisabled(in: output)
        }
    }
}

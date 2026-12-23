import Testing
@testable import ToggleSleepCLI

struct CommandTests {
    @Test(arguments: [
        (["status"], Command.status),
        (["off"], .off),
        (["toggle"], .toggle),
        (["help"], .help),
        (["--help"], .help),
        (["on"], .on(duration: nil)),
        (["on", "--for", "1h30m"], .on(duration: 5400)),
        (["run", "--", "make", "-j8"], .run(["make", "-j8"])),
        (["run", "python", "train.py", "--for", "2h"], .run(["python", "train.py", "--for", "2h"])),
    ])
    func parses(arguments: [String], command: Command) throws {
        #expect(try Command(arguments: arguments) == command)
    }

    @Test(arguments: [
        [],
        ["sleep"],
        ["status", "now"],
        ["on", "2h"],
        ["on", "--for"],
        ["on", "--for", "soon"],
        ["on", "--for", "2h", "extra"],
        ["run"],
        ["run", "--"],
    ])
    func rejects(arguments: [String]) {
        #expect(throws: Command.UsageError.self) {
            try Command(arguments: arguments)
        }
    }
}

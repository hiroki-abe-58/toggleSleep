import Foundation
import ToggleSleepCore

/// What the command line asks for.
enum Command: Equatable {
    case status, off, toggle, help
    case on(duration: TimeInterval?)
    case run([String])

    struct UsageError: Error, Equatable {
        let message: String
    }

    static let usage = """
        usage: togglesleep <command>

          status              Print "on" or "off", and the time a running timer ends.
          on [--for <time>]   Keep the Mac awake, lid closed included.
                              With --for (45m, 2h, 1h30m) it is turned off again afterwards.
          off                 Go back to normal sleep.
          toggle              Switch between on and off.
          run [--] <command>  Keep the Mac awake while <command> runs, then restore the
                              previous state. Exits with the command's status.
          help                Show this text.
        """

    /// - Parameter arguments: the command line without the program name.
    init(arguments: [String]) throws {
        var rest = arguments[...]
        guard let name = rest.popFirst() else {
            throw UsageError(message: "missing command")
        }

        switch name {
        case "status": self = .status
        case "off": self = .off
        case "toggle": self = .toggle
        case "help", "--help", "-h": self = .help
        case "on":
            guard rest.first == "--for" else {
                self = .on(duration: nil)
                break
            }
            rest.removeFirst()
            guard let duration = rest.popFirst().flatMap(DurationText.parse) else {
                throw UsageError(message: "--for needs a time such as 45m, 2h or 1h30m")
            }
            self = .on(duration: duration)
        case "run":
            if rest.first == "--" { rest.removeFirst() }
            guard !rest.isEmpty else {
                throw UsageError(message: "run needs a command")
            }
            // Everything that follows belongs to the command.
            self = .run(Array(rest))
            return
        default:
            throw UsageError(message: "unknown command '\(name)'")
        }

        if let extra = rest.first {
            throw UsageError(message: "unexpected argument '\(extra)'")
        }
    }
}

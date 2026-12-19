import Foundation

/// The system-wide switch that keeps the Mac awake, lid closed included.
/// A protocol so the rules in `SleepController` can be tested without touching the real one.
public protocol SleepSetting: Sendable {
    /// `true` when sleep (including lid-close sleep) is disabled.
    func isEnabled() throws -> Bool
    func setEnabled(_ enabled: Bool) throws
}

/// Reads and changes the `disablesleep` power setting through `pmset`.
///
/// Writing goes through `sudo -n`, so it only works when the sudoers rule installed by
/// `scripts/install.sh` is present. The command lines below must match that rule exactly.
public struct SleepPrevention: SleepSetting {
    public enum Failure: LocalizedError, Equatable {
        case commandFailed(command: String, status: Int32, output: String)
        case settingNotFound

        public var errorDescription: String? {
            switch self {
            case let .commandFailed(command, status, output):
                return "`\(command)` exited with status \(status).\n\(output)"
            case .settingNotFound:
                return "`pmset -g` did not report SleepDisabled."
            }
        }
    }

    private static let pmset = "/usr/bin/pmset"
    private static let sudo = "/usr/bin/sudo"

    public init() {}

    public func isEnabled() throws -> Bool {
        try Self.parseSleepDisabled(in: try Self.run(Self.pmset, ["-g"]))
    }

    public func setEnabled(_ enabled: Bool) throws {
        _ = try Self.run(Self.sudo, ["-n", Self.pmset, "-a", "disablesleep", enabled ? "1" : "0"])
    }

    /// Finds the line that looks like " SleepDisabled\t\t1" in the output of `pmset -g`.
    static func parseSleepDisabled(in output: String) throws -> Bool {
        for line in output.split(separator: "\n") {
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count >= 2, fields[0] == "SleepDisabled" else { continue }
            switch fields[1] {
            case "1": return true
            case "0": return false
            default: throw Failure.settingNotFound
            }
        }
        throw Failure.settingNotFound
    }

    /// Runs a command without a shell and returns its combined stdout and stderr.
    private static func run(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        // One pipe for both streams: nothing can block on an unread second pipe.
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        process.standardInput = FileHandle.nullDevice

        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let output = String(decoding: data, as: UTF8.self)
        guard process.terminationStatus == 0 else {
            throw Failure.commandFailed(
                command: ([executable] + arguments).joined(separator: " "),
                status: process.terminationStatus,
                output: output.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return output
    }
}

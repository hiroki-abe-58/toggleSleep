import Foundation
import ToggleSleepCore

func printError(_ message: String) {
    FileHandle.standardError.write(Data("togglesleep: \(message)\n".utf8))
}

do {
    let command = try Command(arguments: Array(CommandLine.arguments.dropFirst()))
    exit(try await Tool().execute(command))
} catch let error as Command.UsageError {
    printError("\(error.message)\n\n\(Command.usage)")
    exit(EX_USAGE)
} catch let blocked as SleepController.Blocked {
    printError("not turned on: \(Tool.describe(blocked.reason))")
    exit(EXIT_FAILURE)
} catch {
    printError(error.localizedDescription)
    exit(EXIT_FAILURE)
}

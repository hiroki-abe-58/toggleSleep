import Foundation

/// The running command. A global because a C signal handler cannot capture context.
nonisolated(unsafe) private var childPID: pid_t = 0

enum ChildProcess {
    /// Runs `command` (found through PATH) on our stdin, stdout and stderr and waits for it.
    ///
    /// - Returns: its exit status as a shell reports it: 128 + the signal number if a signal
    ///   ended it.
    static func run(_ command: [String]) throws -> Int32 {
        // The terminal sends Ctrl-C and Ctrl-\ to the command as well as to us. Survive
        // them, so the caller can restore the sleep setting once the command has reacted.
        // A handler instead of SIG_IGN, because an ignored signal stays ignored in the child.
        signal(SIGINT) { _ in }
        signal(SIGQUIT) { _ in }

        let arguments = cStrings(command)
        let environment = cStrings(ProcessInfo.processInfo.environment.map { "\($0)=\($1)" })
        defer { (arguments + environment).forEach { free($0) } }

        let error = posix_spawnp(&childPID, command[0], nil, nil, arguments, environment)
        guard error == 0 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(error), userInfo: [
                NSLocalizedDescriptionKey: "\(command[0]): \(String(cString: strerror(error)))",
            ])
        }

        // These reach only us: pass them on.
        signal(SIGTERM) { kill(childPID, $0) }
        signal(SIGHUP) { kill(childPID, $0) }

        var status: Int32 = 0
        while waitpid(childPID, &status, 0) == -1, errno == EINTR {}
        // The layout of a wait status: low 7 bits = terminating signal, next byte = exit code.
        let terminatingSignal = status & 0x7f
        return terminatingSignal == 0 ? (status >> 8) & 0xff : 128 + terminatingSignal
    }

    /// A NULL-terminated array of C strings, as `posix_spawn` takes argv and envp.
    /// The caller frees the elements.
    private static func cStrings(_ strings: [String]) -> [UnsafeMutablePointer<CChar>?] {
        strings.map { strdup($0) } + [nil]
    }
}

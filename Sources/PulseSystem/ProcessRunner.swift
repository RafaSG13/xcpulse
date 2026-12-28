//
//  ProcessRunner.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import Foundation

/// Exit status and captured output of a finished process.
public struct ProcessResult: Sendable, Equatable {
    /// Exit status of the process.
    public var status: Int32
    /// Captured standard output.
    public var stdout: String
    /// Captured standard error.
    public var stderr: String

    /// Creates a result.
    public init(status: Int32, stdout: String, stderr: String) {
        self.status = status
        self.stdout = stdout
        self.stderr = stderr
    }
}

/// Runs external commands.
public protocol CommandRunning: Sendable {
    /// Runs to completion capturing output.
    func run(_ executable: String, _ arguments: [String]) throws -> ProcessResult
    /// Runs with the terminal's stdin/stdout/stderr attached; returns the exit status.
    /// Ctrl-C interrupts the command, not the caller.
    func runAttached(_ executable: String, _ arguments: [String]) throws -> Int32
}

/// `CommandRunning` backed by `Foundation.Process`.
public struct ProcessRunner: CommandRunning {
    /// Creates a runner.
    public init() {}

    /// Captures output through temporary files, so large outputs cannot fill a pipe and deadlock.
    public func run(_ executable: String, _ arguments: [String]) throws -> ProcessResult {
        let tempDir = FileManager.default.temporaryDirectory
        let outUrl = tempDir.appending(component: UUID().uuidString)
        let errUrl = tempDir.appending(component: UUID().uuidString)

        try Data().write(to: outUrl)
        defer { try? FileManager.default.removeItem(at: outUrl) }
        try Data().write(to: errUrl)
        defer { try? FileManager.default.removeItem(at: errUrl) }

        let outHandle = try FileHandle(forWritingTo: outUrl)
        let errorHandle = try FileHandle(forWritingTo: errUrl)

        let process = Process()
        process.standardOutput = outHandle
        process.standardError = errorHandle
        process.arguments = arguments

        process.executableURL = URL(fileURLWithPath: executable)

        try process.run()
        process.waitUntilExit()

        try outHandle.close()
        try errorHandle.close()

        return ProcessResult(
            status: process.terminationStatus,
            stdout: String(decoding: try Data(contentsOf: outUrl), as: UTF8.self),
            stderr: String(decoding: try Data(contentsOf: errUrl), as: UTF8.self)
        )
    }

    /// Runs with the terminal streams inherited from this process, forwarding SIGINT to the child.
    ///
    /// `Process` starts the child in its own process group, so the terminal's Ctrl-C only reaches us.
    /// Not safe to call concurrently: the SIGINT disposition belongs to the whole process.
    public func runAttached(_ executable: String, _ arguments: [String]) throws -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let previousHandler = signal(SIGINT, SIG_IGN)
        defer { signal(SIGINT, previousHandler) }

        try process.run()

        let child = process.processIdentifier
        let interrupts = DispatchSource.makeSignalSource(signal: SIGINT, queue: .global())
        interrupts.setEventHandler { kill(child, SIGINT) }
        interrupts.resume()
        defer { interrupts.cancel() }

        process.waitUntilExit()
        return process.terminationStatus
    }
}

//
//  Simulator.swift
//  xcpulse
//

import Foundation
import PulseSystem

/// Errors raised by PulseSim.
public enum SimError: Error, Equatable, CustomStringConvertible {
    /// `simctl` exited with a non-zero status.
    case commandFailed(arguments: [String], status: Int32, stderr: String)
    /// The simulator reported an appearance that is neither light nor dark.
    case appearanceUnavailable(String)

    public var description: String {
        switch self {
        case .commandFailed(_, let status, let stderr):
            "simctl failed (\(status)): \(stderr.trimmingCharacters(in: .whitespacesAndNewlines))"
        case .appearanceUnavailable(let value):
            "appearance not available: \(value)"
        }
    }
}

/// A simulator driven through `xcrun simctl`.
public struct Simulator: Sendable {
    private static let xcrun = "/usr/bin/xcrun"

    private let device: String
    private let runner: any CommandRunning

    /// `device` is a UDID, a name or "booted" (any booted simulator).
    public init(device: String = "booted", runner: some CommandRunning = ProcessRunner()) {
        self.device = device
        self.runner = runner
    }

    /// Runs and returns stdout; throws ``SimError/commandFailed(arguments:status:stderr:)`` on non-zero status.
    @discardableResult
    public func run(_ command: SimCommand) throws -> String {
        let arguments = command.arguments(device: device)
        let result = try runner.run(Self.xcrun, arguments)
        guard result.status == 0 else {
            throw SimError.commandFailed(
                arguments: arguments, status: result.status, stderr: result.stderr)
        }
        return result.stdout
    }

    /// Runs with the terminal attached, so Ctrl-C stops the command; returns the exit status.
    public func runAttached(_ command: SimCommand) throws -> Int32 {
        try runner.runAttached(Self.xcrun, command.arguments(device: device))
    }

    /// Sets the opposite of the current appearance and returns it.
    /// Throws ``SimError/appearanceUnavailable(_:)`` when the runtime has no appearance.
    public func toggleAppearance() throws -> Appearance {
        let value = try run(.getAppearance).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let current = Appearance(rawValue: value) else {
            throw SimError.appearanceUnavailable(value)
        }
        let opposite: Appearance = current == .dark ? .light : .dark
        try run(.setAppearance(opposite))
        return opposite
    }
}

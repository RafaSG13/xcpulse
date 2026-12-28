//
//  AgentCommand.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import ArgumentParser
import Foundation
import PulseStore
import PulseSystem

struct AgentCommand: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "agent",
        abstract: "Manage the background agent that records builds.",
        subcommands: [
            AgentInstall.self,
            AgentUninstall.self,
            AgentStatus.self,
        ]
    )

    /// The user's graphical session, as `launchctl` names it.
    static var domain: String { "gui/\(getuid())" }

    static var service: String { "\(domain)/\(LaunchAgent.label)" }

    static var logURL: URL {
        PulseHome.directory().appending(path: "sync.log").absoluteURL
    }

    static func launchctl(_ arguments: String...) throws -> ProcessResult {
        try ProcessRunner().run("/bin/launchctl", arguments)
    }
}

enum AgentError: Error, Equatable, CustomStringConvertible {
    case notInstalledBinary
    case bootstrapFailed(stderr: String)

    var description: String {
        switch self {
        case .notInstalledBinary:
            "run the installed binary (make install, then: xcpulse agent install)"
        case .bootstrapFailed(let stderr):
            "launchctl bootstrap failed: \(stderr.trimmingCharacters(in: .whitespacesAndNewlines))"
        }
    }
}

//
//  AgentInstall.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import ArgumentParser
import Foundation
import PulseStore
import PulseSystem

struct AgentInstall: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "install",
        abstract: "Record builds automatically every 10 minutes."
    )

    func run() throws {
        // The plist stores this path, so it must outlive `swift build` and `swift package clean`.
        guard
            let executable = Bundle.main.executableURL?.resolvingSymlinksInPath()
                .path(percentEncoded: false),
            !executable.contains("/.build/")
        else {
            throw AgentError.notInstalledBinary
        }

        let home = PulseHome.directory().absoluteURL
        let logPath = AgentCommand.logURL.path(percentEncoded: false)

        // launchd does not inherit the terminal's environment.
        var environment: [String: String] = [:]
        if let custom = ProcessInfo.processInfo.environment["XCPULSE_HOME"], !custom.isEmpty {
            environment["XCPULSE_HOME"] = home.path(percentEncoded: false)
        }

        let agent = LaunchAgent(
            executablePath: executable, logPath: logPath, environment: environment)
        let plistURL = LaunchAgent.defaultPlistURL

        let fileManager = FileManager.default
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        try fileManager.createDirectory(
            at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try agent.plistData().write(to: plistURL, options: .atomic)

        // Unload a previous version; fails harmlessly when there is none.
        _ = try AgentCommand.launchctl("bootout", AgentCommand.service)
        let bootstrap = try AgentCommand.launchctl(
            "bootstrap", AgentCommand.domain, plistURL.path(percentEncoded: false))
        guard bootstrap.status == 0 else {
            throw AgentError.bootstrapFailed(stderr: bootstrap.stderr)
        }

        print("Installed: syncing builds every 10 minutes. Log: \(logPath)")
    }
}

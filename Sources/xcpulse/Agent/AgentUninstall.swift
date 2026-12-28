//
//  AgentUninstall.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import ArgumentParser
import Foundation
import PulseSystem

struct AgentUninstall: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "uninstall",
        abstract: "Stop recording builds automatically."
    )

    func run() throws {
        // Fails harmlessly when the agent is not loaded.
        _ = try AgentCommand.launchctl("bootout", AgentCommand.service)

        let plistURL = LaunchAgent.defaultPlistURL
        if FileManager.default.fileExists(atPath: plistURL.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: plistURL)
        }

        print("Uninstalled.")
    }
}

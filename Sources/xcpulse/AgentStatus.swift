//
//  AgentStatus.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import ArgumentParser
import Foundation

struct AgentStatus: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Show whether the agent is loaded and when it last ran."
    )

    func run() throws {
        guard try AgentCommand.launchctl("print", AgentCommand.service).status == 0 else {
            print("Not installed.")
            return
        }
        print("Installed. Last run: \(lastRun())")
    }

    /// Modification date of the log, or "never" when there is none.
    private func lastRun() -> String {
        let path = AgentCommand.logURL.path(percentEncoded: false)
        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        guard let date = attributes?[.modificationDate] as? Date else { return "never" }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }
}

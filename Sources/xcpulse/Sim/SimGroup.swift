//
//  SimGroup.swift
//  xcpulse
//

import ArgumentParser
import Foundation
import PulseSim
import PulseStore

struct SimGroup: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "sim",
        abstract: "Shortcuts for the iOS simulator.",
        subcommands: [
            SimOpen.self,
            SimLinks.self,
            SimPush.self,
            SimPerm.self,
            SimStatusBar.self,
            SimAppearance.self,
            SimContainer.self,
            SimScreenshot.self,
            SimRecord.self,
            SimLocation.self,
        ]
    )
}

/// Options shared by every command that talks to a simulator.
struct SimOptions: ParsableArguments {
    @Option(help: "Simulator name or UDID, or \"booted\" for any booted one.")
    var device: String = "booted"

    var simulator: Simulator { Simulator(device: device) }
}

/// Destination of a screenshot or recording.
struct SimOutput {
    /// Absolute path of `output`, or a dated file on the Desktop when there is none.
    static func path(_ output: String?, extension fileExtension: String) -> String {
        if let output {
            return URL(filePath: output).absoluteURL.path(percentEncoded: false)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name = "xcpulse-\(formatter.string(from: Date())).\(fileExtension)"
        return FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Desktop/\(name)").path(percentEncoded: false)
    }
}

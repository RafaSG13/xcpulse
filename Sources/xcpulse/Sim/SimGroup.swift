//
//  SimGroup.swift
//  xcpulse
//

import ArgumentParser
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

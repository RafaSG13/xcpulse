//
//  SimContainer.swift
//  xcpulse
//

import ArgumentParser
import Foundation
import PulseStore
import PulseSystem

struct SimContainer: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "container",
        abstract: "Open an app's data container in Finder and print its path."
    )

    @Option(name: .customLong("bundle-id"), help: "App to open (default: bundleID in config.json).")
    var bundleID: String?

    @OptionGroup var options: SimOptions

    func run() throws {
        let bundleID = try PulseConfig.load(from: PulseHome.directory())
            .bundleID(explicit: bundleID)
        let path = try options.simulator.run(.appDataContainer(bundleID: bundleID))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        print(path)

        // `open` writes its own errors to the terminal.
        let status = try ProcessRunner().runAttached("/usr/bin/open", [path])
        guard status == 0 else { throw ExitCode(status) }
    }
}

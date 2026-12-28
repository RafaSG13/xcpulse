//
//  SimPush.swift
//  xcpulse
//

import ArgumentParser
import PulseStore

struct SimPush: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "push",
        abstract: "Send a push notification to an app."
    )

    @Argument(help: "A .json payload, or the name of a push in config.json.")
    var payload: String

    @Option(
        name: .customLong("bundle-id"), help: "App to notify (default: bundleID in config.json).")
    var bundleID: String?

    @OptionGroup var options: SimOptions

    func run() throws {
        let config = try PulseConfig.load(from: PulseHome.directory())
        let path = try config.resolvePush(payload)
        try options.simulator.run(
            .push(bundleID: config.bundleID(explicit: bundleID), payloadPath: path))
        print("Pushed \(payload)")
    }
}

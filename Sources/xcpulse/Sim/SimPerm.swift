//
//  SimPerm.swift
//  xcpulse
//

import ArgumentParser
import PulseSim
import PulseStore

extension PrivacyAction: ExpressibleByArgument {}

struct SimPerm: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "perm",
        abstract: "Grant, revoke or reset an app permission.",
        discussion: """
            Services: all, calendar, contacts, location, location-always, photos, microphone, \
            reminders, siri and others; see: xcrun simctl help privacy.
            """
    )

    @Argument(help: "What to do with the permission.")
    var action: PrivacyAction

    @Argument(help: "Permission to change, such as photos.")
    var service: String

    @Option(
        name: .customLong("bundle-id"),
        help:
            "App to change (default: bundleID in config.json; reset without it affects every app)."
    )
    var bundleID: String?

    @OptionGroup var options: SimOptions

    func run() throws {
        var target = bundleID
        if action != .reset {
            target = try PulseConfig.load(from: PulseHome.directory()).bundleID(explicit: bundleID)
        }
        try options.simulator.run(.privacy(action, service: service, bundleID: target))
        print("\(action.rawValue) \(service)")
    }
}

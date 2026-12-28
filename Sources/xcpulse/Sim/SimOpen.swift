//
//  SimOpen.swift
//  xcpulse
//

import ArgumentParser
import PulseStore

struct SimOpen: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "open",
        abstract: "Open a URL or a link from config.json."
    )

    @Argument(help: "A URL, or the name of a link (see: xcpulse sim links).")
    var link: String

    @OptionGroup var options: SimOptions

    func run() throws {
        let url = try PulseConfig.load(from: PulseHome.directory()).resolveLink(link)
        try options.simulator.run(.openURL(url))
        print("Opened \(url)")
    }
}

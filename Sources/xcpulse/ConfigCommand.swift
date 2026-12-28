//
//  ConfigCommand.swift
//  xcpulse
//

import ArgumentParser
import Foundation
import PulseStore

struct ConfigCommand: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "Locate the configuration file.",
        subcommands: [ConfigPath.self]
    )
}

struct ConfigPath: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "path",
        abstract: "Print the path of config.json, which you edit by hand.",
        discussion: """
            Example:
            {
              "bundleID": "com.example.demo",
              "links": { "home": "demo://home" },
              "pushes": { "order": "~/push/order.json" }
            }
            """
    )

    func run() throws {
        print(
            PulseConfig.fileURL(in: PulseHome.directory()).absoluteURL.path(percentEncoded: false))
    }
}

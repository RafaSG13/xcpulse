// The Swift Programming Language
// https://docs.swift.org/swift-book

import ArgumentParser

@main
struct XCPulse: ParsableCommand {
    static let configuration: CommandConfiguration = CommandConfiguration(
        commandName: "xcpulse",
        version: "0.1.0-dev",
        subcommands: [
            BuildsCommand.self,
            AgentCommand.self,
            SizeCommand.self,
            SimGroup.self,
            ConfigCommand.self,
        ]
    )
}

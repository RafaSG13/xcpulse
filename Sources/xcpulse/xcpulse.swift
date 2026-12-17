// The Swift Programming Language
// https://docs.swift.org/swift-book

import ArgumentParser

@main
struct XCPulse: ParsableCommand {
    static let configuration: CommandConfiguration = CommandConfiguration(
        commandName: "xcpulse",
        version: "0.1.0-dev"
    )

    func run() throws {
        print("xcpulse")
    }
}

struct FirstArgumentParser: ParsableCommand {

    @Argument(help: "phrase to repeat")
    var phrase: String

    @Option(help: "The times we repeat an argument")
    var count: Int = .zero

    func run() throws {
        for _ in 0..<count {
            print(phrase)
        }
    }
}

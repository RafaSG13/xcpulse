//
//  SimScreenshot.swift
//  xcpulse
//

import ArgumentParser
import PulseSim

struct SimScreenshot: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "screenshot",
        abstract: "Save a PNG of the simulator's screen and print its path."
    )

    @Option(help: "File to write (default: xcpulse-<date>.png on the Desktop).")
    var output: String?

    @OptionGroup var options: SimOptions

    func run() throws {
        let path = SimOutput.path(output, extension: "png")
        try options.simulator.run(.screenshot(path: path))
        print(path)
    }
}

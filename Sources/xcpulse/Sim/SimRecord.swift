//
//  SimRecord.swift
//  xcpulse
//

import ArgumentParser
import PulseSim

struct SimRecord: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "record",
        abstract: "Record the simulator's screen until you press Ctrl-C."
    )

    @Option(help: "File to write, replacing it (default: xcpulse-<date>.mov on the Desktop).")
    var output: String?

    @OptionGroup var options: SimOptions

    func run() throws {
        let path = SimOutput.path(output, extension: "mov")
        print("Recording… press Ctrl-C to stop")

        // simctl writes its own errors to the terminal, and closes the video on Ctrl-C.
        let status = try options.simulator.runAttached(.recordVideo(path: path))
        guard status == 0 else { throw ExitCode(status) }
        print("Saved \(path)")
    }
}

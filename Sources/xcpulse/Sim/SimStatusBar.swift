//
//  SimStatusBar.swift
//  xcpulse
//

import ArgumentParser

struct SimStatusBar: ParsableCommand {

    enum Action: String, CaseIterable, ExpressibleByArgument {
        case clean, reset
    }

    static let configuration = CommandConfiguration(
        commandName: "statusbar",
        abstract: "Show a clean status bar (9:41, full signal and battery) or restore it."
    )

    @Argument(help: "What to do with the status bar.")
    var action: Action

    @OptionGroup var options: SimOptions

    func run() throws {
        switch action {
        case .clean:
            try options.simulator.run(.statusBarClean)
            print("Status bar cleaned")
        case .reset:
            try options.simulator.run(.statusBarReset)
            print("Status bar reset")
        }
    }
}

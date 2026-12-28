//
//  SimAppearance.swift
//  xcpulse
//

import ArgumentParser
import PulseSim

struct SimAppearance: ParsableCommand {

    enum Mode: String, CaseIterable, ExpressibleByArgument {
        case light, dark, toggle
    }

    static let configuration = CommandConfiguration(
        commandName: "appearance",
        abstract: "Switch between light and dark."
    )

    @Argument(help: "Appearance to set.")
    var mode: Mode

    @OptionGroup var options: SimOptions

    func run() throws {
        let simulator = options.simulator
        let appearance: Appearance
        switch mode {
        case .light:
            appearance = .light
            try simulator.run(.setAppearance(appearance))
        case .dark:
            appearance = .dark
            try simulator.run(.setAppearance(appearance))
        case .toggle:
            appearance = try simulator.toggleAppearance()
        }
        print("Appearance: \(appearance.rawValue)")
    }
}

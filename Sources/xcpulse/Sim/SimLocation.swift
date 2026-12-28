//
//  SimLocation.swift
//  xcpulse
//

import ArgumentParser

struct SimLocation: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "location",
        abstract: "Simulate a fixed location.",
        discussion: """
            Put -- before the first negative coordinate, and options before it:
            xcpulse sim location 40.4168 -- -3.7038
            """
    )

    @Argument(help: "Latitude in degrees, from -90 to 90.")
    var latitude: Double

    @Argument(help: "Longitude in degrees, from -180 to 180.")
    var longitude: Double

    @OptionGroup var options: SimOptions

    func validate() throws {
        guard (-90...90).contains(latitude) else {
            throw ValidationError("latitude must be between -90 and 90")
        }
        guard (-180...180).contains(longitude) else {
            throw ValidationError("longitude must be between -180 and 180")
        }
    }

    func run() throws {
        try options.simulator.run(.location(latitude: latitude, longitude: longitude))
        print("Location set to \(latitude),\(longitude)")
    }
}

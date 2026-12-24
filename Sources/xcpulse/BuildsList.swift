//
//  BuildsList.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 24/12/2026.
//

import ArgumentParser
import Foundation
import PulseAnalysis
import PulseFormat
import PulseStore

struct BuildsList: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "List recorded builds, newest first."
    )

    @Option(help: "Maximum number of builds to list.")
    var limit: Int = 20

    @Option(
        name: [.customShort("p"), .customLong("project")], help: "Only list builds of this project."
    )
    var project: String?

    @Option(
        name: [.customShort("s"), .customLong("scheme")], help: "Only list builds of this scheme.")
    var scheme: String?

    func validate() throws {
        guard limit > 0 else {
            throw ValidationError("limit must be greater than 0")
        }
    }

    func run() throws {
        let records = try BuildStore(directory: PulseHome.directory()).load()
        guard !records.isEmpty else {
            print("No builds recorded yet. Run: xcpulse builds sync")
            return
        }

        let query = BuildQuery(project: project, scheme: scheme, limit: limit)
        let matches = query.apply(to: records)
        guard !matches.isEmpty else {
            print("No builds match the given filters.")
            return
        }
        print(buildsTable(matches))
    }
}

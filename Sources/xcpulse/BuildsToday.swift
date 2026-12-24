//
//  BuildsToday.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 24/12/2026.
//

import ArgumentParser
import Foundation
import PulseAnalysis
import PulseFormat
import PulseStore

struct BuildsToday: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "today",
        abstract: "Show how long you waited for Xcode builds today."
    )

    func run() throws {
        let records = try BuildStore(directory: PulseHome.directory()).load()
        guard let summary = todaySummary(records, now: Date(), calendar: .current) else {
            print("Today: no builds yet.")
            return
        }

        let noun = summary.count == 1 ? "build" : "builds"
        print(
            "Today: \(summary.count) \(noun), \(formatDuration(summary.total)) waiting "
                + "(median \(formatDuration(summary.median)), p90 \(formatDuration(summary.p90)), "
                + "longest \(formatDuration(summary.longest)))")
    }
}

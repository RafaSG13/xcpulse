//
//  BuildsCompare.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 25/12/2026.
//

import ArgumentParser
import Foundation
import PulseAnalysis
import PulseFormat
import PulseModel
import PulseStore

struct BuildsCompare: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "compare",
        abstract: "Compare build times of the last days against the days before."
    )

    @Option(help: "Length in days of each window.")
    var days: Int = 7

    @Option(help: "Percent change above which a difference is not noise.")
    var threshold: Double = 10

    func validate() throws {
        guard days > 0 else {
            throw ValidationError("days must be greater than 0")
        }
        guard threshold >= 0 else {
            throw ValidationError("threshold must not be negative")
        }
    }

    func run() throws {
        let records = try BuildStore(directory: PulseHome.directory()).load()
        let comparisons = compareWindows(
            records, now: Date(), days: days, thresholdPercent: threshold)
        guard !comparisons.isEmpty else {
            print("No builds in the last \(days * 2) day(s).")
            return
        }

        let rows = comparisons.map { comparison in
            [
                comparison.project,
                comparison.scheme,
                describe(comparison.base),
                describe(comparison.head),
                comparison.deltaPercent.map(formatPercent) ?? "-",
                comparison.verdict.rawValue,
            ]
        }
        print(
            renderTable(
                headers: ["PROJECT", "SCHEME", "BASE", "HEAD", "DELTA", "VERDICT"], rows: rows))
    }

    private func describe(_ summary: DurationSummary?) -> String {
        guard let summary else { return "-" }
        return "\(formatDuration(summary.median)) (\(summary.count))"
    }
}

//
//  BuildsStats.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 24/12/2026.
//

import ArgumentParser
import Foundation
import PulseAnalysis
import PulseFormat
import PulseStore

struct BuildsStats: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "stats",
        abstract: "Show build time statistics per day."
    )

    @Option(help: "Number of days to include, counting today.")
    var days: Int = 7

    func validate() throws {
        guard days > 0 else {
            throw ValidationError("days must be greater than 0")
        }
    }

    func run() throws {
        let calendar = Calendar.current
        let records = try BuildStore(directory: PulseHome.directory()).load()

        let today = calendar.startOfDay(for: Date())
        guard let since = calendar.date(byAdding: .day, value: -(days - 1), to: today) else {
            throw ValidationError("days is out of range")
        }

        let totals = dailyTotals(records, calendar: calendar).filter { $0.day >= since }
        guard !totals.isEmpty else {
            print("No builds in the last \(days) day(s).")
            return
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"

        let rows = totals.map { total in
            [
                formatter.string(from: total.day),
                String(total.summary.count),
                formatDuration(total.summary.total),
                formatDuration(total.summary.median),
                formatDuration(total.summary.p90),
                formatDuration(total.summary.longest),
            ]
        }
        print(
            renderTable(
                headers: ["DAY", "BUILDS", "TOTAL", "MEDIAN", "P90", "LONGEST"], rows: rows))

        let count = totals.reduce(0) { $0 + $1.summary.count }
        let total = totals.reduce(0) { $0 + $1.summary.total }
        print("Total: \(count) builds, \(formatDuration(total)) waiting")
    }
}

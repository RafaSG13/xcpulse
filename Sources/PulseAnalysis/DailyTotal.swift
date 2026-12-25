//
//  DailyTotal.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 24/12/2026.
//

import Foundation
import PulseModel

/// Duration summary of the builds started on one calendar day.
public struct DailyTotal: Sendable, Equatable {
    /// Start of the day (`calendar.startOfDay`).
    public var day: Date
    /// Summary of that day's build durations.
    public var summary: DurationSummary
}

/// Totals per day for `action == .build` records only; days ascending.
public func dailyTotals(_ builds: [BuildRecord], calendar: Calendar) -> [DailyTotal] {
    let byDay = Dictionary(grouping: builds.filter { $0.action == .build }) {
        calendar.startOfDay(for: $0.startedAt)
    }

    return byDay.keys.sorted().compactMap { day in
        summarize(byDay[day, default: []].map(\.duration)).map {
            DailyTotal(day: day, summary: $0)
        }
    }
}

/// Summary of `action == .build` records started on the same calendar day as `now`; `nil` if none.
public func todaySummary(
    _ builds: [BuildRecord],
    now: Date,
    calendar: Calendar
) -> DurationSummary? {
    summarize(
        builds
            .filter { $0.action == .build && calendar.isDate($0.startedAt, inSameDayAs: now) }
            .map(\.duration))
}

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

/// One calendar day, with or without builds.
public struct DaySlot: Sendable, Equatable {
    /// Start of the day (`calendar.startOfDay`).
    public var day: Date
    /// Summary of that day's build durations; `nil` if nothing was built.
    public var summary: DurationSummary?
}

/// The `days` calendar days ending on the day of `now`, oldest first, including days without builds.
public func lastDays(
    _ builds: [BuildRecord],
    days: Int,
    now: Date,
    calendar: Calendar
) -> [DaySlot] {
    let totals = Dictionary(
        uniqueKeysWithValues: dailyTotals(builds, calendar: calendar).map { ($0.day, $0.summary) })

    return (0..<max(days, 0)).reversed().compactMap { offset in
        calendar.date(byAdding: .day, value: -offset, to: now).map {
            let day = calendar.startOfDay(for: $0)
            return DaySlot(day: day, summary: totals[day])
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

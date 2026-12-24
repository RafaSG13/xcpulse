//
//  DurationSummary.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 24/12/2026.
//

import Foundation

/// Summary statistics of a set of durations, in seconds.
public struct DurationSummary: Sendable, Equatable {

    /// Number of durations summarized.
    public var count: Int
    /// Sum of all durations.
    public var total: TimeInterval
    /// Middle value; the mean of the two middle values when `count` is even.
    public var median: TimeInterval
    /// 90th percentile by nearest rank.
    public var p90: TimeInterval
    /// Largest duration.
    public var longest: TimeInterval

}

/// Summarizes `durations`, or returns `nil` for an empty input.
public func summarize(_ durations: [TimeInterval]) -> DurationSummary? {
    guard !durations.isEmpty else { return nil }
    var total: TimeInterval = .zero
    var longest: TimeInterval = .zero
    let sorted = durations.sorted()
    let median: TimeInterval
    let p90: TimeInterval

    for duration in sorted {
        total += duration
        if duration > longest {
            longest = duration
        }
    }

    let middlePoint = sorted.count / 2

    if sorted.count % 2 == 0 {
        median = (sorted[middlePoint - 1] + sorted[middlePoint]) / 2
    } else {
        median = sorted[middlePoint]
    }

    let rank = Int((0.9 * Double(sorted.count)).rounded(.up))
    p90 = sorted[max(rank, 1) - 1]

    return DurationSummary(
        count: durations.count, total: total, median: median, p90: p90, longest: longest)
}

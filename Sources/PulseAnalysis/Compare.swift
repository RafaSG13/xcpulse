//
//  Compare.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 25/12/2026.
//

import Foundation
import PulseModel

/// Outcome of comparing two time windows of one scheme.
public enum Verdict: String, Sendable, Equatable {
    case regression, improvement, noise
    case insufficientData = "insufficient data"
}

/// Builds each window needs before a scheme gets a verdict.
public let defaultMinSamples = 5

/// How many builds a scheme still needs before it can be compared.
public struct Shortfall: Sendable, Equatable {
    public var scheme: String
    /// Zero when the scheme already has enough builds.
    public var missing: Int

    /// Creates a shortfall.
    public init(scheme: String, missing: Int) {
        self.scheme = scheme
        self.missing = missing
    }
}

/// The shortfall of the most recently built scheme, given the `comparisons` made of `builds`;
/// `nil` if nothing was ever built.
public func latestShortfall(
    _ builds: [BuildRecord],
    comparisons: [SchemeComparison],
    minSamples: Int = defaultMinSamples
) -> Shortfall? {
    let latest = builds.filter { $0.action == .build }.max { $0.startedAt < $1.startedAt }
    guard let latest else { return nil }
    // A scheme with no comparable build in either window has no comparison at all.
    let comparison = comparisons.first {
        $0.project == latest.project && $0.scheme == latest.scheme
    }
    let missing =
        max(minSamples - (comparison?.base?.count ?? 0), 0)
        + max(minSamples - (comparison?.head?.count ?? 0), 0)
    return Shortfall(scheme: latest.scheme, missing: missing)
}

/// Median build time of one (project, scheme) in the base window versus the head window.
public struct SchemeComparison: Sendable, Equatable {
    public var project: String
    public var scheme: String
    public var base: DurationSummary?
    public var head: DurationSummary?
    /// `nil` unless both sides exist.
    public var deltaPercent: Double?
    public var verdict: Verdict
}

/// Ids of the builds that started from scratch: the first `.build` of each (project, scheme) after
/// a `.clean` of it. The manifest does not say so, hence it is derived from the history.
public func cleanBuildIDs(_ builds: [BuildRecord]) -> Set<String> {
    var cleaned: Set<SchemeKey> = []
    var ids: Set<String> = []
    for build in builds.sorted(by: { $0.startedAt < $1.startedAt }) {
        let key = SchemeKey(project: build.project, scheme: build.scheme)
        switch build.action {
        case .clean: cleaned.insert(key)
        case .build: if cleaned.remove(key) != nil { ids.insert(build.id) }
        case .other: break
        }
    }
    return ids
}

/// Compares the last `days` days (head, `[now - days*86400, now)`) with the `days` before (base).
///
/// Only successful incremental `.build` records count: see ``cleanBuildIDs(_:)``.
/// Sorted: regression, improvement, noise, insufficientData; inside each group by
/// `deltaPercent` descending (nil last), then scheme.
public func compareWindows(
    _ builds: [BuildRecord],
    now: Date,
    days: Int,
    thresholdPercent: Double,
    minSamples: Int = defaultMinSamples
) -> [SchemeComparison] {
    groupDurations(builds, now: now, days: days)
        .map { key, durations in
            makeComparison(
                key: key, durations: durations,
                thresholdPercent: thresholdPercent, minSamples: minSamples)
        }
        .sorted(by: isOrderedBefore)
}

private struct SchemeKey: Hashable {
    var project: String
    var scheme: String
}

private struct WindowDurations {
    var base: [TimeInterval] = []
    var head: [TimeInterval] = []
}

/// Splits comparable builds by `startedAt` into base and head windows, grouped by scheme.
private func groupDurations(
    _ builds: [BuildRecord], now: Date, days: Int
) -> [SchemeKey: WindowDurations] {
    let window = TimeInterval(days) * 86400
    let headStart = now.addingTimeInterval(-window)
    let baseStart = now.addingTimeInterval(-2 * window)

    var groups: [SchemeKey: WindowDurations] = [:]
    let clean = cleanBuildIDs(builds)
    for build in builds where build.isComparableBuild && !clean.contains(build.id) {
        let key = SchemeKey(project: build.project, scheme: build.scheme)
        if (headStart..<now).contains(build.startedAt) {
            groups[key, default: WindowDurations()].head.append(build.duration)
        } else if (baseStart..<headStart).contains(build.startedAt) {
            groups[key, default: WindowDurations()].base.append(build.duration)
        }
    }
    return groups
}

private func makeComparison(
    key: SchemeKey, durations: WindowDurations, thresholdPercent: Double, minSamples: Int
) -> SchemeComparison {
    let base = summarize(durations.base)
    let head = summarize(durations.head)
    let delta = deltaPercent(base: base, head: head)
    return SchemeComparison(
        project: key.project, scheme: key.scheme, base: base, head: head,
        deltaPercent: delta,
        verdict: verdict(
            delta: delta, base: base, head: head,
            thresholdPercent: thresholdPercent, minSamples: minSamples))
}

/// `nil` unless both sides exist and the base median is positive.
private func deltaPercent(base: DurationSummary?, head: DurationSummary?) -> Double? {
    guard let base, let head, base.median > 0 else { return nil }
    return (head.median - base.median) / base.median * 100
}

private func verdict(
    delta: Double?, base: DurationSummary?, head: DurationSummary?,
    thresholdPercent: Double, minSamples: Int
) -> Verdict {
    guard let delta, let base, let head, base.count >= minSamples, head.count >= minSamples
    else { return .insufficientData }
    if delta > thresholdPercent { return .regression }
    if delta < -thresholdPercent { return .improvement }
    return .noise
}

/// Verdict group first, then `deltaPercent` descending (nil last), then scheme and project.
private func isOrderedBefore(_ lhs: SchemeComparison, _ rhs: SchemeComparison) -> Bool {
    if lhs.verdict.sortRank != rhs.verdict.sortRank {
        return lhs.verdict.sortRank < rhs.verdict.sortRank
    }
    switch (lhs.deltaPercent, rhs.deltaPercent) {
    case (let left?, let right?) where left != right: return left > right
    case (_?, nil): return true
    case (nil, _?): return false
    default: break
    }
    if lhs.scheme != rhs.scheme { return lhs.scheme < rhs.scheme }
    return lhs.project < rhs.project
}

extension Verdict {
    fileprivate var sortRank: Int {
        switch self {
        case .regression: 0
        case .improvement: 1
        case .noise: 2
        case .insufficientData: 3
        }
    }
}

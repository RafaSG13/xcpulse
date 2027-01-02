//
//  PanelData.swift
//  xcpulse
//

import Foundation
import PulseAnalysis
import PulseModel

/// What one refresh read from DerivedData and the history, and what the panel shows of it.
struct PanelData: Sendable {
    /// The whole history; everything below it up to `links` is derived by `show(project:now:calendar:)`.
    var records: [BuildRecord] = []
    var sizes: [SizeSnapshot] = []
    /// Projects in the history.
    var projects: [String] = []
    /// Project being shown; `nil` for all of them.
    var project: String?
    var today: DurationSummary?
    /// The last 7 days, oldest first.
    var week: [DaySlot] = []
    /// Last 5 builds, newest first.
    var recent: [BuildRecord] = []
    /// Schemes whose median build time got worse over the last 7 days.
    var regressions: [SchemeComparison] = []
    /// What the latest built scheme lacks to be compared; shown when there are no regressions.
    var shortfall: Shortfall?
    /// Last two sizes of the most recently built app.
    var sizeDiff: SizeDiff?
    /// Favorite links of `config.json`, by name.
    var links: [String: String] = [:]
    var syncedAt: Date?
    var error: String?

    /// Recomputes what the panel shows from the history of `name`, or of every project if it
    /// is `nil` or has no builds.
    mutating func show(project name: String?, now: Date, calendar: Calendar) {
        projects = projectNames(records)
        project = resolveProject(name, in: projects)
        let builds = BuildQuery(project: project).apply(to: records)

        today = todaySummary(builds, now: now, calendar: calendar)
        week = lastDays(builds, days: 7, now: now, calendar: calendar)
        recent = Array(builds.prefix(5))
        let comparisons = compareWindows(builds, now: now, days: 7, thresholdPercent: 10)
        regressions = comparisons.filter { $0.verdict == .regression }
        shortfall = latestShortfall(builds, comparisons: comparisons)
        // Sizes are per app, not per project: those of a project are the ones its builds produced.
        let measured = project == nil ? sizes : snapshots(sizes, of: builds)
        // Fails only when there is nothing to compare yet.
        sizeDiff = (try? latestPair(in: measured, source: .build))
            .map { diffSizes(base: $0.base, head: $0.head) }
    }
}

/// Something the user asked for in the panel.
enum PanelAction {
    case sync
    case openLink(String)
    case screenshot, cleanStatusBar, resetStatusBar, toggleAppearance
    case setOpensAtLogin(Bool)
    case quit
}

//
//  BarModel.swift
//  xcpulse
//

import Foundation
import Observation
import PulseAnalysis
import PulseModel
import PulseStore
import PulseXcode

/// State shown in the menu bar, refreshed from DerivedData and the history.
@MainActor @Observable final class BarModel {
    private(set) var today: DurationSummary?
    /// Last 5 builds, newest first.
    private(set) var recent: [BuildRecord] = []
    /// Schemes whose median build time got worse over the last 7 days.
    private(set) var regressions: [SchemeComparison] = []
    /// Last two sizes of the most recently built app.
    private(set) var latestSizeDiff: SizeDiff?
    private(set) var lastSync: Date?
    private(set) var lastError: String?

    private var loop: Task<Void, Never>?
    private var isRefreshing = false

    /// Launches the 60 s refresh loop once.
    func start() {
        guard loop == nil else { return }
        loop = Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }

    /// Scans, syncs and loads off the main actor; a call during another refresh does nothing.
    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        let snapshot = await Self.sync(
            derivedDataRoot: DerivedDataScanner.defaultRoot,
            home: PulseHome.directory(),
            now: .now,
            calendar: .current)

        if let history = snapshot.history {
            today = history.today
            recent = history.recent
            regressions = history.regressions
        }
        latestSizeDiff = snapshot.sizeDiff
        if let syncedAt = snapshot.syncedAt {
            lastSync = syncedAt
        }
        lastError = snapshot.error
    }

    private struct History: Sendable {
        var today: DurationSummary?
        var recent: [BuildRecord]
        var regressions: [SchemeComparison]
    }

    private struct Snapshot: Sendable {
        var history: History?
        var sizeDiff: SizeDiff?
        var syncedAt: Date?
        var error: String?
    }

    /// Does what `xcpulse builds sync` does, so the builds recorded here still get their sizes.
    @concurrent
    private static func sync(
        derivedDataRoot: URL, home: URL, now: Date, calendar: Calendar
    ) async -> Snapshot {
        var snapshot = Snapshot()
        let store = BuildStore(directory: home)

        do {
            let scan = try DerivedDataScanner(root: derivedDataRoot).scan()
            let added = try store.sync(scanned: scan.builds).added
            snapshot.syncedAt = now

            let sizes = ProductsLocator(derivedDataRoot: derivedDataRoot).measureSizes(of: added)
            try SizeStore(directory: home).append(sizes.snapshots)
            snapshot.error = sizes.warnings.first ?? scan.problems.first?.description
        } catch {
            snapshot.error = "\(error)"
        }

        // Loaded even after a failed sync: the history outlives DerivedData.
        do {
            let records = try store.load()
            snapshot.history = History(
                today: todaySummary(records, now: now, calendar: calendar),
                recent: BuildQuery(limit: 5).apply(to: records),
                regressions: compareWindows(records, now: now, days: 7, thresholdPercent: 10)
                    .filter { $0.verdict == .regression }
            )
        } catch {
            snapshot.error = "\(error)"
        }

        do {
            let sizes = try SizeStore(directory: home).load()
            // Fails only when there is nothing to compare yet.
            snapshot.sizeDiff = (try? latestPair(in: sizes, source: .build))
                .map { diffSizes(base: $0.base, head: $0.head) }
        } catch {
            snapshot.error = "\(error)"
        }

        return snapshot
    }
}

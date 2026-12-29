//
//  BarModel.swift
//  xcpulse
//

import Foundation
import Observation
import PulseAnalysis
import PulseModel
import PulseSim
import PulseStore
import PulseXcode
import ServiceManagement

/// State shown in the menu bar, refreshed from DerivedData and the history.
@MainActor @Observable final class BarModel {
    private(set) var today: DurationSummary?
    /// Last 5 builds, newest first.
    private(set) var recent: [BuildRecord] = []
    /// Schemes whose median build time got worse over the last 7 days.
    private(set) var regressions: [SchemeComparison] = []
    /// Last two sizes of the most recently built app.
    private(set) var latestSizeDiff: SizeDiff?
    /// Favorite links of `config.json`, by name.
    private(set) var links: [String: String] = [:]
    private(set) var lastSync: Date?

    /// Whether the app is a login item. The user can also change it in System Settings.
    private(set) var opensAtLogin = false

    /// Kept apart so the periodic refresh does not erase a failed action.
    private var refreshError: String?
    private var actionError: String?
    var lastError: String? { actionError ?? refreshError }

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

        opensAtLogin = SMAppService.mainApp.status == .enabled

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
        links = snapshot.links
        if let syncedAt = snapshot.syncedAt {
            lastSync = syncedAt
        }
        refreshError = snapshot.error
    }

    /// Adds the app to the login items, or removes it.
    func setOpensAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            actionError = nil
        } catch {
            actionError = "open at login: \(error.localizedDescription)"
        }
        let status = SMAppService.mainApp.status
        opensAtLogin = status == .enabled
        if enabled && status == .requiresApproval {
            actionError = "allow xcpulse in System Settings > General > Login Items"
        }
    }

    /// Runs a command on the booted simulator off the main actor.
    func perform(_ command: SimCommand) async {
        await runSimulator { try $0.run(command) }
    }

    /// Switches the booted simulator between light and dark.
    func toggleAppearance() async {
        await runSimulator { _ = try $0.toggleAppearance() }
    }

    private func runSimulator(_ action: @escaping @Sendable (Simulator) throws -> Void) async {
        actionError = await Self.run(action)
    }

    /// The error message of `action`, or `nil` if it succeeded.
    @concurrent
    private static func run(
        _ action: @Sendable (Simulator) throws -> Void
    ) async -> String? {
        do {
            try action(Simulator())
            return nil
        } catch {
            return "\(error)"
        }
    }

    private struct History: Sendable {
        var today: DurationSummary?
        var recent: [BuildRecord]
        var regressions: [SchemeComparison]
    }

    private struct Snapshot: Sendable {
        var history: History?
        var sizeDiff: SizeDiff?
        var links: [String: String] = [:]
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

        do {
            snapshot.links = try PulseConfig.load(from: home).links
        } catch {
            snapshot.error = "\(error)"
        }

        return snapshot
    }
}

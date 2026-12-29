//
//  BarModel.swift
//  xcpulse
//

import AppKit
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
    private(set) var data = PanelData()
    /// What the last simulator action did.
    private(set) var notice: String?

    /// Whether the app is a login item. The user can also change it in System Settings.
    private(set) var opensAtLogin = false

    /// Kept apart so the periodic refresh does not erase a failed action.
    private var actionError: String?
    var lastError: String? { actionError ?? data.error }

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

        data = await Self.sync(
            previous: data,
            derivedDataRoot: DerivedDataScanner.defaultRoot,
            home: PulseHome.directory(),
            now: .now,
            calendar: .current)
    }

    /// Adds the app to the login items, or removes it.
    private func setOpensAtLogin(_ enabled: Bool) {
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

    /// Carries out what the user asked for in the panel.
    func perform(_ action: PanelAction) {
        switch action {
        case .sync:
            Task { await refresh() }
        case .openLink(let url):
            runSimulator(done: "Link opened") { try $0.run(.openURL(url)) }
        case .screenshot:
            let path = SimOutput.path(nil, extension: "png")
            runSimulator(done: "Screenshot saved to the Desktop") {
                try $0.run(.screenshot(path: path))
            }
        case .cleanStatusBar:
            runSimulator(done: "Status bar cleaned") { try $0.run(.statusBarClean) }
        case .resetStatusBar:
            runSimulator(done: "Status bar restored") { try $0.run(.statusBarReset) }
        case .toggleAppearance:
            runSimulator(done: "Appearance switched") { _ = try $0.toggleAppearance() }
        case .setOpensAtLogin(let enabled):
            setOpensAtLogin(enabled)
        case .quit:
            NSApplication.shared.terminate(nil)
        }
    }

    private func runSimulator(
        done: String, _ action: @escaping @Sendable (Simulator) throws -> Void
    ) {
        notice = nil
        Task {
            actionError = await Self.run(action)
            notice = actionError == nil ? done : nil
        }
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

    /// Does what `xcpulse builds sync` does, so the builds recorded here still get their sizes.
    /// Whatever cannot be read keeps its `previous` history.
    @concurrent
    private static func sync(
        previous: PanelData, derivedDataRoot: URL, home: URL, now: Date, calendar: Calendar
    ) async -> PanelData {
        var next = previous
        next.sizeDiff = nil
        next.links = [:]
        next.error = nil
        let store = BuildStore(directory: home)

        do {
            let scan = try DerivedDataScanner(root: derivedDataRoot).scan()
            let added = try store.sync(scanned: scan.builds).added
            next.syncedAt = now

            let sizes = ProductsLocator(derivedDataRoot: derivedDataRoot).measureSizes(of: added)
            try SizeStore(directory: home).append(sizes.snapshots)
            next.error = sizes.warnings.first ?? scan.problems.first?.description
        } catch {
            next.error = "\(error)"
        }

        // Loaded even after a failed sync: the history outlives DerivedData.
        do {
            let records = try store.load()
            next.today = todaySummary(records, now: now, calendar: calendar)
            next.week = lastDays(records, days: 7, now: now, calendar: calendar)
            next.recent = BuildQuery(limit: 5).apply(to: records)
            next.regressions = compareWindows(records, now: now, days: 7, thresholdPercent: 10)
                .filter { $0.verdict == .regression }
        } catch {
            next.error = "\(error)"
        }

        do {
            let sizes = try SizeStore(directory: home).load()
            // Fails only when there is nothing to compare yet.
            next.sizeDiff = (try? latestPair(in: sizes, source: .build))
                .map { diffSizes(base: $0.base, head: $0.head) }
        } catch {
            next.error = "\(error)"
        }

        do {
            next.links = try PulseConfig.load(from: home).links
        } catch {
            next.error = "\(error)"
        }

        return next
    }
}

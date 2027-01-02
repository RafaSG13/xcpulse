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

    /// Project the user picked, even if the history has no builds of it.
    private var selectedProject: String?

    private var loop: Task<Void, Never>?
    private var watch: Task<Void, Never>?
    private var isRefreshing = false
    /// A refresh was asked for while another was running, which may have already scanned.
    private var needsRefresh = false

    /// Launches once the refresh after each build and the 60 s loop that backs it up.
    func start() {
        guard loop == nil else { return }
        loop = Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: .seconds(60))
            }
        }
        watch = Task {
            let changes = DerivedDataWatcher.changes(root: DerivedDataScanner.defaultRoot)
            for await _ in changes {
                await refresh()
            }
        }
    }

    /// Scans, syncs and loads off the main actor; a call during another refresh makes it run again.
    func refresh() async {
        guard !isRefreshing else {
            needsRefresh = true
            return
        }
        isRefreshing = true
        defer { isRefreshing = false }

        opensAtLogin = SMAppService.mainApp.status == .enabled

        repeat {
            needsRefresh = false
            var next = await Self.sync(
                previous: data,
                derivedDataRoot: DerivedDataScanner.defaultRoot,
                home: PulseHome.directory(),
                now: .now)
            // Filtered here, so a project picked during the sync is not lost.
            next.show(project: selectedProject, now: .now, calendar: .current)
            data = next
        } while needsRefresh
    }

    /// Shows only the builds of `project`, or of every project if it is `nil`.
    func select(project: String?) {
        selectedProject = project
        data.show(project: project, now: .now, calendar: .current)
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
        previous: PanelData, derivedDataRoot: URL, home: URL, now: Date
    ) async -> PanelData {
        var next = previous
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
            next.records = try store.load()
        } catch {
            next.error = "\(error)"
        }

        do {
            next.sizes = try SizeStore(directory: home).load()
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

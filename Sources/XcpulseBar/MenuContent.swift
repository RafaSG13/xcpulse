//
//  MenuContent.swift
//  xcpulse
//

import AppKit
import PulseAnalysis
import PulseFormat
import PulseSim
import SwiftUI

/// Items of the menu bar menu.
struct MenuContent: View {
    let model: BarModel

    var body: some View {
        Text(todayLine)

        Divider()

        ForEach(model.recent) { build in
            Text(
                "\(formatTime(build.startedAt)) \(build.scheme) \(formatDuration(build.duration)) \(build.status.rawValue)"
            )
        }

        Divider()

        if model.regressions.isEmpty {
            Text("No build regressions")
        }
        ForEach(model.regressions.indices, id: \.self) { index in
            Text(regressionLine(model.regressions[index]))
        }
        if let diff = model.latestSizeDiff {
            Text(
                "Size: \(diff.head.bundleID) \(formatByteDelta(diff.totalDelta)) vs previous build"
            )
        }

        Divider()

        Menu("Simulator") {
            ForEach(model.links.sorted(by: { $0.key < $1.key }), id: \.key) { name, url in
                Button(name) { perform(.openURL(url)) }
            }
            if !model.links.isEmpty {
                Divider()
            }
            Button("Clean status bar") { perform(.statusBarClean) }
            Button("Reset status bar") { perform(.statusBarReset) }
            Button("Toggle appearance") {
                Task { await model.toggleAppearance() }
            }
            Button("Screenshot to Desktop") {
                perform(.screenshot(path: SimOutput.path(nil, extension: "png")))
            }
        }

        Divider()

        Button("Sync now") {
            Task { await model.refresh() }
        }
        Text("Last sync: \(model.lastSync.map { formatTime($0) } ?? "–")")
        if let error = model.lastError {
            Text(error.replacing("\n", with: " "))
        }
        Toggle(
            "Open at login",
            isOn: Binding(get: { model.opensAtLogin }, set: { model.setOpensAtLogin($0) })
        )
        Button("Quit") {
            NSApplication.shared.terminate(nil)
        }
    }

    private func perform(_ command: SimCommand) {
        Task { await model.perform(command) }
    }

    private func regressionLine(_ comparison: SchemeComparison) -> String {
        // A regression always has both a delta and a head summary.
        let delta = formatPercent(comparison.deltaPercent ?? 0)
        let median = formatDuration(comparison.head?.median ?? 0)
        return "⚠︎ \(comparison.scheme) \(delta) (\(median))"
    }

    private var todayLine: String {
        let count = model.today?.count ?? 0
        let builds = count == 1 ? "build" : "builds"
        return "Today: \(count) \(builds) · \(formatDuration(model.today?.total ?? 0))"
    }
}

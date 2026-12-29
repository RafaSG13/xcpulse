//
//  MenuContent.swift
//  xcpulse
//

import AppKit
import PulseFormat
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

        Button("Sync now") {
            Task { await model.refresh() }
        }
        Text("Last sync: \(model.lastSync.map { formatTime($0) } ?? "–")")
        if let error = model.lastError {
            Text(error.replacing("\n", with: " "))
        }
        Button("Quit") {
            NSApplication.shared.terminate(nil)
        }
    }

    private var todayLine: String {
        let count = model.today?.count ?? 0
        let builds = count == 1 ? "build" : "builds"
        return "Today: \(count) \(builds) · \(formatDuration(model.today?.total ?? 0))"
    }
}

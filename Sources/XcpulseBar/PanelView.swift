//
//  PanelView.swift
//  xcpulse
//

import Charts
import PulseAnalysis
import PulseFormat
import PulseModel
import SwiftUI

/// Panel that opens from the menu bar item.
struct PanelView: View {
    let data: PanelData
    /// Project being shown; `nil` for all of them.
    @Binding var project: String?
    let opensAtLogin: Bool
    /// Result of the last simulator action.
    let notice: String?
    let error: String?
    let perform: (PanelAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !data.projects.isEmpty {
                projectPicker
            }
            header
            if data.week.contains(where: { $0.summary != nil }) {
                weekChart
            }
            if data.shortfall != nil || data.sizeDiff != nil {
                alerts
            }
            recentBuilds
            simulator
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 340)
        .tint(.brand)
    }

    private var projectPicker: some View {
        Picker("Project", selection: $project) {
            Text("All projects").tag(String?.none)
            ForEach(data.projects, id: \.self) { name in
                Text(name).tag(String?.some(name))
            }
        }
        .labelsHidden()
    }

    // MARK: Today

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Waiting on Xcode today")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Text(formatDuration(data.today?.total ?? 0))
                    .font(.system(size: 32, weight: .semibold))
                    .monospacedDigit()
                Text(todayDetail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer()
            Button {
                perform(.sync)
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(PanelButtonStyle())
            .keyboardShortcut("r")
            .help(syncHelp)
            .accessibilityLabel("Sync now")
        }
    }

    private var todayDetail: String {
        guard let today = data.today else { return "No builds yet today" }
        let builds = today.count == 1 ? "build" : "builds"
        return "\(today.count) \(builds), median \(formatDuration(today.median))"
    }

    private var syncHelp: String {
        data.syncedAt.map { "Sync now (last sync \(formatTime($0)))" } ?? "Sync now"
    }

    private var weekChart: some View {
        Chart(data.week, id: \.day) { slot in
            // Seven consecutive days, so the weekday name identifies each one.
            BarMark(
                x: .value("Day", weekday(slot.day, .abbreviated)),
                y: .value("Seconds", slot.summary?.total ?? 0),
                width: .ratio(0.62)
            )
            .cornerRadius(3)
            .foregroundStyle(
                slot.day == data.week.last?.day ? Color.brand : Color.brand.opacity(0.35)
            )
            .accessibilityLabel(weekday(slot.day, .wide))
            .accessibilityValue(formatDuration(slot.summary?.total ?? 0))
        }
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let day = value.as(String.self) {
                        Text(day)
                            .font(.system(size: 10))
                            .foregroundStyle(Color.secondary)
                    }
                }
            }
        }
        .frame(height: 64)
    }

    /// Weekday in English, like the rest of the interface.
    private func weekday(_ day: Date, _ width: Date.FormatStyle.Symbol.Weekday) -> String {
        day.formatted(.dateTime.weekday(width).locale(Locale(identifier: "en_US")))
    }

    // MARK: Alerts

    private var alerts: some View {
        VStack(alignment: .leading, spacing: 6) {
            if data.regressions.isEmpty, let shortfall = data.shortfall {
                Text(regressionNote(shortfall))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            ForEach(data.regressions.prefix(3), id: \.name) { comparison in
                alertRow(
                    symbol: "exclamationmark.triangle.fill",
                    color: Color.caution,
                    title: "\(comparison.scheme) is slower",
                    detail:
                        "median \(formatDuration(comparison.base?.median ?? 0)) → \(formatDuration(comparison.head?.median ?? 0))",
                    value: formatPercent(comparison.deltaPercent ?? 0))
            }
            if data.regressions.count > 3 {
                Text("\(data.regressions.count - 3) more: xcpulse builds compare")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            if let diff = data.sizeDiff {
                alertRow(
                    symbol: "shippingbox.fill",
                    color: diff.totalDelta > 0 ? Color.caution : Color.brand,
                    title: diff.head.bundleID,
                    detail: "size vs previous build",
                    value: formatByteDelta(diff.totalDelta))
            }
        }
    }

    /// Why there is no regression warning.
    private func regressionNote(_ shortfall: Shortfall) -> String {
        guard shortfall.missing > 0 else { return "No build regressions" }
        let builds = shortfall.missing == 1 ? "build" : "builds"
        return "\(shortfall.scheme): \(shortfall.missing) more \(builds) needed to compare"
    }

    private func alertRow(
        symbol: String, color: Color, title: String, detail: String, value: String
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(color)
                .frame(width: 16)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.fill, in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }

    // MARK: Builds

    private var recentBuilds: some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle("Recent builds")
            if data.recent.isEmpty {
                Text("Build in Xcode and it shows up here within a minute.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            ForEach(data.recent) { build in
                buildRow(build)
            }
        }
    }

    private func buildRow(_ build: BuildRecord) -> some View {
        let status = appearance(of: build.status)
        return HStack(spacing: 8) {
            Image(systemName: status.symbol)
                .foregroundStyle(status.color)
                .frame(width: 16)
                .accessibilityLabel(build.status.rawValue)
            Text(
                build.action == .build ? build.scheme : "\(build.scheme) (\(build.action.rawValue))"
            )
            .font(.system(size: 12))
            .lineLimit(1)
            .truncationMode(.middle)
            Spacer(minLength: 8)
            Text(formatTime(build.startedAt))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(formatDuration(build.duration))
                .font(.system(size: 12, weight: .medium))
                .frame(minWidth: 52, alignment: .trailing)
        }
        .monospacedDigit()
        .help(
            "\(build.project): \(build.status.rawValue), \(build.errors) errors, \(build.warnings) warnings"
        )
        .accessibilityElement(children: .combine)
    }

    private func appearance(of status: BuildStatus) -> (symbol: String, color: Color) {
        switch status {
        case .succeeded: ("checkmark.circle.fill", Color.brand)
        case .warnings: ("exclamationmark.circle.fill", Color.caution)
        case .failed: ("xmark.circle.fill", Color.failure)
        case .cancelled: ("minus.circle.fill", Color.secondary)
        case .unknown: ("questionmark.circle.fill", Color.secondary)
        }
    }

    // MARK: Simulator

    private var simulator: some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle("Booted simulator")
            HStack(spacing: 6) {
                tile("Screenshot", "camera", .screenshot)
                tile("Clean bar", "wand.and.sparkles", .cleanStatusBar)
                tile("Reset bar", "arrow.uturn.backward", .resetStatusBar)
                tile("Light/Dark", "circle.lefthalf.filled", .toggleAppearance)
            }
            if !data.links.isEmpty {
                Menu {
                    ForEach(data.links.sorted(by: { $0.key < $1.key }), id: \.key) { name, url in
                        Button(name) { perform(.openLink(url)) }
                    }
                } label: {
                    Label("Open deep link", systemImage: "link")
                        .font(.system(size: 12))
                }
            }
            if let notice {
                Text(notice)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func tile(_ title: String, _ symbol: String, _ action: PanelAction) -> some View {
        Button {
            perform(action)
        } label: {
            VStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 15))
                    .frame(height: 18)
                Text(title)
                    .font(.system(size: 10))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PanelButtonStyle())
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let error {
                Label(error.replacing("\n", with: " "), systemImage: "exclamationmark.octagon.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.failure)
                    .lineLimit(3)
                    .help(error)
                    .textSelection(.enabled)
            }
            HStack {
                Toggle(
                    "Open at login",
                    isOn: Binding(get: { opensAtLogin }, set: { perform(.setOpensAtLogin($0)) })
                )
                .toggleStyle(.checkbox)
                Spacer()
                Button("Quit") { perform(.quit) }
                    .buttonStyle(.plain)
                    .keyboardShortcut("q")
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 11))
        }
    }
}

extension SchemeComparison {
    /// Two projects can have a scheme with the same name.
    fileprivate var name: String { "\(project)/\(scheme)" }
}

/// Filled control that darkens under the pointer and when pressed.
private struct PanelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Highlight(configuration: configuration)
    }

    private struct Highlight: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .padding(.horizontal, 7)
                .padding(.vertical, 7)
                .background(Color.fill, in: .rect(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            Color.brand.opacity(
                                configuration.isPressed ? 0.25 : isHovered ? 0.12 : 0)
                        )
                        .allowsHitTesting(false)
                }
                .contentShape(.rect)
                .onHover { isHovered = $0 }
        }
    }
}

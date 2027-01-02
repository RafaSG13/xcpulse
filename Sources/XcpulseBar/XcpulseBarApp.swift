//
//  XcpulseBarApp.swift
//  xcpulse
//

import AppKit
import PulseFormat
import SwiftUI

@main
struct XcpulseBarApp: App {
    @State private var model: BarModel
    /// Last project picked in the panel; empty for all of them.
    @AppStorage("project") private var savedProject = ""

    init() {
        // Without an Info.plist the process would show up in the Dock.
        NSApplication.shared.setActivationPolicy(.accessory)
        let model = BarModel()
        model.select(project: _savedProject.wrappedValue.isEmpty ? nil : _savedProject.wrappedValue)
        model.start()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        MenuBarExtra {
            PanelView(
                data: model.data,
                project: Binding(
                    get: { model.data.project },
                    set: {
                        savedProject = $0 ?? ""
                        model.select(project: $0)
                    }),
                opensAtLogin: model.opensAtLogin,
                notice: model.notice,
                error: model.lastError,
                perform: model.perform
            )
            .task { await model.refresh() }
        } label: {
            Label(title, systemImage: symbol)
                .labelStyle(.titleAndIcon)
        }
        .menuBarExtraStyle(.window)
    }

    private var title: String {
        model.data.today.map { formatDurationShort($0.total) } ?? "–"
    }

    /// A warning replaces the hammer while some scheme is slower.
    private var symbol: String {
        model.data.regressions.isEmpty ? "hammer" : "exclamationmark.triangle"
    }
}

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

    init() {
        // Without an Info.plist the process would show up in the Dock.
        NSApplication.shared.setActivationPolicy(.accessory)
        let model = BarModel()
        model.start()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            Label(title, systemImage: "hammer")
                .labelStyle(.titleAndIcon)
        }
        .menuBarExtraStyle(.menu)
    }

    private var title: String {
        let time = model.today.map { formatDurationShort($0.total) } ?? "–"
        return model.regressions.isEmpty ? time : "⚠︎ \(time)"
    }
}

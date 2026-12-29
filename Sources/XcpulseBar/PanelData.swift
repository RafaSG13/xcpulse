//
//  PanelData.swift
//  xcpulse
//

import Foundation
import PulseAnalysis
import PulseModel

/// What one refresh read from DerivedData and the history.
struct PanelData: Sendable {
    var today: DurationSummary?
    /// The last 7 days, oldest first.
    var week: [DaySlot] = []
    /// Last 5 builds, newest first.
    var recent: [BuildRecord] = []
    /// Schemes whose median build time got worse over the last 7 days.
    var regressions: [SchemeComparison] = []
    /// Last two sizes of the most recently built app.
    var sizeDiff: SizeDiff?
    /// Favorite links of `config.json`, by name.
    var links: [String: String] = [:]
    var syncedAt: Date?
    var error: String?
}

/// Something the user asked for in the panel.
enum PanelAction {
    case sync
    case openLink(String)
    case screenshot, cleanStatusBar, resetStatusBar, toggleAppearance
    case setOpensAtLogin(Bool)
    case quit
}

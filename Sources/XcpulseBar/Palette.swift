//
//  Palette.swift
//  xcpulse
//

import AppKit
import SwiftUI

/// Colors of the panel on top of the system ones, readable in light and dark.
extension Color {
    /// Brand emerald.
    static let brand = adaptive(light: 0x047857, dark: 0x34D399)
    static let caution = adaptive(light: 0xB45309, dark: 0xFBBF24)
    static let failure = adaptive(light: 0xB91C1C, dark: 0xF87171)
    /// Background of rows and buttons.
    static let fill = Color.primary.opacity(0.07)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                let hex = isDark ? dark : light
                return NSColor(
                    srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                    green: CGFloat((hex >> 8) & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255,
                    alpha: 1)
            })
    }
}

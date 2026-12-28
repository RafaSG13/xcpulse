//
//  AppBundleInfo.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 28/12/2026.
//

import PulseModel

/// Identity and size breakdown of an iOS `.app` bundle.
public struct AppBundleInfo: Sendable, Equatable {
    /// `CFBundleIdentifier` of the app.
    public var bundleID: String
    /// `CFBundleShortVersionString`, "?" if missing.
    public var version: String
    /// `CFBundleVersion`, "?" if missing.
    public var buildNumber: String
    /// `CFBundleExecutable` of the app.
    public var executableName: String
    /// Parts of the app, largest first.
    public var components: [SizeComponent]
}

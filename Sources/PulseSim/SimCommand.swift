//
//  SimCommand.swift
//  xcpulse
//

/// What `simctl privacy` does with a permission.
public enum PrivacyAction: String, Sendable, CaseIterable {
    case grant, revoke, reset
}

/// Interface style of a simulator.
public enum Appearance: String, Sendable, CaseIterable {
    case light, dark
}

/// A `simctl` operation, described as data.
public enum SimCommand: Sendable, Equatable {
    /// Opens a web URL or a deep link.
    case openURL(String)
    /// Sends the push notification stored in a JSON file.
    case push(bundleID: String, payloadPath: String)
    /// Changes a permission; without a bundle ID it applies to every app (`reset` only).
    case privacy(PrivacyAction, service: String, bundleID: String?)
    /// Shows 9:41 with full signal and battery, as in App Store screenshots.
    case statusBarClean
    /// Restores the real status bar.
    case statusBarReset
    /// Switches between light and dark.
    case setAppearance(Appearance)
    /// Prints the current appearance.
    case getAppearance
    /// Prints the path of an app's data container.
    case appDataContainer(bundleID: String)
    /// Saves a PNG of the screen.
    case screenshot(path: String)
    /// Records the screen until interrupted, replacing any existing file.
    case recordVideo(path: String)
    /// Simulates a fixed location.
    case location(latitude: Double, longitude: Double)

    /// Arguments for `/usr/bin/xcrun`, starting with "simctl".
    public func arguments(device: String) -> [String] {
        switch self {
        case .openURL(let url):
            ["simctl", "openurl", device, url]
        case .push(let bundleID, let payloadPath):
            ["simctl", "push", device, bundleID, payloadPath]
        case .privacy(let action, let service, let bundleID):
            ["simctl", "privacy", device, action.rawValue, service] + (bundleID.map { [$0] } ?? [])
        case .statusBarClean:
            [
                "simctl", "status_bar", device, "override",
                "--time", "9:41",
                "--dataNetwork", "wifi",
                "--wifiMode", "active",
                "--wifiBars", "3",
                "--cellularMode", "active",
                "--cellularBars", "4",
                "--batteryState", "charged",
                "--batteryLevel", "100",
            ]
        case .statusBarReset:
            ["simctl", "status_bar", device, "clear"]
        case .setAppearance(let appearance):
            ["simctl", "ui", device, "appearance", appearance.rawValue]
        case .getAppearance:
            ["simctl", "ui", device, "appearance"]
        case .appDataContainer(let bundleID):
            ["simctl", "get_app_container", device, bundleID, "data"]
        case .screenshot(let path):
            ["simctl", "io", device, "screenshot", path]
        case .recordVideo(let path):
            ["simctl", "io", device, "recordVideo", "--codec=h264", "--force", path]
        case .location(let latitude, let longitude):
            ["simctl", "location", device, "set", "\(latitude),\(longitude)"]
        }
    }
}

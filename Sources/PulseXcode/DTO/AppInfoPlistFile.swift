//
//  AppInfoPlistFile.swift
//  xcpulse
//

/// Subset of an app bundle's `Info.plist` that xcpulse reads.
struct AppInfoPlistFile: Decodable {
    let bundleID: String
    let executableName: String
    let version: String?
    let buildNumber: String?

    enum CodingKeys: String, CodingKey {
        case bundleID = "CFBundleIdentifier"
        case executableName = "CFBundleExecutable"
        case version = "CFBundleShortVersionString"
        case buildNumber = "CFBundleVersion"
    }
}

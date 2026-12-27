//
//  LaunchAgent.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import Foundation

/// launchd user agent that periodically runs `xcpulse builds sync`.
public struct LaunchAgent: Sendable, Equatable {
    /// launchd job label.
    public static let label = "com.rafasg13.xcpulse.sync"
    /// Path of the `xcpulse` binary.
    public var executablePath: String
    /// Seconds between runs.
    public var intervalSeconds: Int
    /// File receiving both stdout and stderr.
    public var logPath: String
    /// `EnvironmentVariables` of the job; omitted from the plist when empty.
    public var environment: [String: String]

    /// Creates an agent description.
    public init(
        executablePath: String,
        intervalSeconds: Int = 600,
        logPath: String,
        environment: [String: String] = [:]
    ) {
        self.executablePath = executablePath
        self.intervalSeconds = intervalSeconds
        self.logPath = logPath
        self.environment = environment
    }

    /// XML plist: Label, ProgramArguments [executablePath, "builds", "sync"], StartInterval, RunAtLoad true,
    /// StandardOutPath = StandardErrorPath = logPath, EnvironmentVariables (if any).
    public func plistData() throws -> Data {
        var dict: [String: Any] = [
            "Label": Self.label,
            "ProgramArguments": [executablePath, "builds", "sync"],
            "StartInterval": intervalSeconds,
            "RunAtLoad": true,
            "StandardOutPath": logPath,
            "StandardErrorPath": logPath,
        ]

        if !environment.isEmpty {
            dict["EnvironmentVariables"] = environment
        }

        return try PropertyListSerialization.data(
            fromPropertyList: dict,
            format: .xml,
            options: 0
        )
    }

    /// ~/Library/LaunchAgents/com.rafasg13.xcpulse.sync.plist
    public static var defaultPlistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(components: "Library/LaunchAgents/com.rafasg13.xcpulse.sync.plist")
    }
}

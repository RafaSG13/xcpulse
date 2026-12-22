//
//  PulseHome.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

import Foundation

/// Location of xcpulse's local data directory.
public enum PulseHome {
    /// `$XCPULSE_HOME` if set and non-empty, else `~/Library/Application Support/xcpulse`.
    public static func directory(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        if let path = environment["XCPULSE_HOME"], !path.isEmpty {
            return URL(filePath: path, directoryHint: .isDirectory)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/xcpulse", directoryHint: .isDirectory)
    }
}

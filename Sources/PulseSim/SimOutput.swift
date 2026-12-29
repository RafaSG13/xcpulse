//
//  SimOutput.swift
//  xcpulse
//

import Foundation

/// Destination of a screenshot or recording.
public enum SimOutput {
    /// Absolute path of `output`, or a dated file on the Desktop when there is none.
    public static func path(
        _ output: String?,
        extension fileExtension: String,
        now: Date = .now,
        timeZone: TimeZone = .current,
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> String {
        if let output {
            return URL(filePath: output).absoluteURL.path(percentEncoded: false)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name = "xcpulse-\(formatter.string(from: now)).\(fileExtension)"
        return home.appending(path: "Desktop/\(name)").path(percentEncoded: false)
    }
}

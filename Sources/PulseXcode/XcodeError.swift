//
//  XcodeError.swift
//  xcpulse
//

/// Errors raised while reading Xcode data.
public enum XcodeError: Error, Equatable, CustomStringConvertible {
    case unreadableManifest(path: String, reason: String)
    case derivedDataNotFound(path: String)
    case notAnAppBundle(path: String)
    case unsupportedInput(path: String)
    case appNotFound(path: String)
    case multipleApps(path: String)
    case unzipFailed(path: String, reason: String)

    /// Lowercase human-readable message.
    public var description: String {
        switch self {
        case .unreadableManifest(let path, let reason):
            "\(path): unreadable manifest (\(reason))"
        case .derivedDataNotFound(let path):
            "derived data not found at \(path)"
        case .notAnAppBundle(let path):
            "\(path): not an iOS .app bundle"
        case .unsupportedInput(let path):
            "\(path): expected .app, .ipa or .xcarchive"
        case .appNotFound(let path):
            "\(path): no .app inside"
        case .multipleApps(let path):
            "\(path): more than one .app inside"
        case .unzipFailed(let path, let reason):
            "\(path): cannot unzip (\(reason))"
        }
    }
}

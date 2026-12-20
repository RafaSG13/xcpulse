//
//  XcodeError.swift
//  xcpulse
//

/// Errors raised while reading Xcode data.
public enum XcodeError: Error, Equatable, CustomStringConvertible {
    case unreadableManifest(path: String, reason: String)
    case derivedDataNotFound(path: String)

    /// Lowercase human-readable message.
    public var description: String {
        switch self {
        case .unreadableManifest(let path, let reason):
            "\(path): unreadable manifest (\(reason))"
        case .derivedDataNotFound(let path):
            "derived data not found at \(path)"
        }
    }
}

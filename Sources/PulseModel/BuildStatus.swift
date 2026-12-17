//
//  BuildStatus.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 17/12/2026.
//

public enum BuildStatus: String, Codable, Sendable, CaseIterable {
    case succeeded, warnings, failed, cancelled, unknown
    /// "S" → .succeeded, "W" → .warnings, "E" → .failed, "C" → .cancelled, otherwise .unknown.
    public init(manifestCode: String) {
        switch manifestCode.uppercased() {
        case "S": self = .succeeded
        case "W": self = .warnings
        case "E": self = .failed
        case "C": self = .cancelled
        default: self = .unknown
        }
    }
}

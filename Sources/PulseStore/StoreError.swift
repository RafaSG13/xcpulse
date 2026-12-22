//
//  StoreError.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

/// Errors raised by PulseStore.
public enum StoreError: Error, Equatable, CustomStringConvertible {
    /// A line of a JSONL file could not be decoded.
    case corruptLine(file: String, line: Int, reason: String)

    public var description: String {
        switch self {
        case .corruptLine(let file, let line, let reason):
            return "corrupt line \(line) in \(file): \(reason)"
        }
    }
}

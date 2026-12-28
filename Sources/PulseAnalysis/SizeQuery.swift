//
//  SizeQuery.swift
//  xcpulse
//

import Foundation
import PulseModel

/// Filters and limits size snapshots, newest first.
public struct SizeQuery: Sendable, Equatable {
    /// Bundle identifier to keep, compared case-insensitively. `nil` keeps all apps.
    public var bundleID: String?
    /// Maximum number of snapshots returned.
    public var limit: Int

    /// Creates a query.
    public init(bundleID: String? = nil, limit: Int) {
        self.bundleID = bundleID
        self.limit = limit
    }

    /// Filters by bundle identifier, sorts by `recordedAt` descending, then takes `limit`.
    public func apply(to snapshots: [SizeSnapshot]) -> [SizeSnapshot] {
        let matches = snapshots.filter { snapshot in
            guard let bundleID else { return true }
            return snapshot.bundleID.caseInsensitiveCompare(bundleID) == .orderedSame
        }
        return Array(matches.sorted { $0.recordedAt > $1.recordedAt }.prefix(max(limit, 0)))
    }
}

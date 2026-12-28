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
    /// Source to keep. `nil` keeps all sources.
    public var source: SizeSource?
    /// Maximum number of snapshots returned.
    public var limit: Int

    /// Creates a query.
    public init(bundleID: String? = nil, source: SizeSource? = nil, limit: Int) {
        self.bundleID = bundleID
        self.source = source
        self.limit = limit
    }

    /// Filters by bundle identifier and source, sorts by `recordedAt` descending, then takes `limit`.
    public func apply(to snapshots: [SizeSnapshot]) -> [SizeSnapshot] {
        let matches = snapshots.filter { snapshot in
            if let source, snapshot.source != source { return false }
            guard let bundleID else { return true }
            return snapshot.bundleID.caseInsensitiveCompare(bundleID) == .orderedSame
        }
        return Array(matches.sorted { $0.recordedAt > $1.recordedAt }.prefix(max(limit, 0)))
    }
}

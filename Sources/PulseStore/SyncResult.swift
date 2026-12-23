//
//  SyncResult.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 23/12/2026.
//

import PulseModel

/// Outcome of ``BuildStore/sync(scanned:)``.
public struct SyncResult: Sendable, Equatable {
    /// Newly stored records, sorted by `startedAt` ascending.
    public var added: [BuildRecord]
    /// Records in the store after syncing.
    public var total: Int

    /// Creates a result.
    public init(added: [BuildRecord], total: Int) {
        self.added = added
        self.total = total
    }
}

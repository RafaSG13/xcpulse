//
//  BuildStore.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

import Foundation
import PulseModel

/// Append-only JSONL store of ``BuildRecord`` (one JSON object per line).
public struct BuildStore: Sendable {
    /// Directory holding `builds.jsonl`.
    public let directory: URL

    /// Creates a store rooted at `directory` (created lazily on first append).
    public init(directory: URL) {
        self.directory = directory
    }

    /// Location of the JSONL file.
    public var fileURL: URL {
        directory.appending(path: "builds.jsonl")
    }

    /// Loads every record; returns `[]` if the file does not exist.
    /// Throws ``StoreError/corruptLine(file:line:reason:)`` on an undecodable line.
    public func load() throws -> [BuildRecord] {
        try file.load()
    }

    /// Appends records, one per line. Creates directory and file if needed; `[]` is a no-op.
    public func append(_ records: [BuildRecord]) throws {
        try file.append(records)
    }

    private var file: JSONLinesFile<BuildRecord> {
        JSONLinesFile(url: fileURL)
    }

    /// Appends the scanned records whose `id` is not in the store yet (also deduplicating within `scanned`).
    /// `added` is sorted by `startedAt` ascending; `total` is the record count after syncing.
    /// Holds ``StoreLock`` so concurrent syncs, even from other processes, cannot duplicate records.
    public func sync(scanned: [BuildRecord]) throws -> SyncResult {
        try StoreLock.withExclusiveLock(in: directory) {
            let existing = Set(try load().map(\.id))
            var seen = existing
            let new =
                scanned
                .filter { seen.insert($0.id).inserted }
                .sorted { $0.startedAt < $1.startedAt }
            try append(new)
            return SyncResult(added: new, total: existing.count + new.count)
        }
    }
}

//
//  SizeStore.swift
//  xcpulse
//

import Foundation
import PulseModel

/// Append-only JSONL store of ``SizeSnapshot`` (one JSON object per line).
public struct SizeStore: Sendable {
    /// Directory holding `sizes.jsonl`.
    public let directory: URL

    /// Creates a store rooted at `directory` (created lazily on first append).
    public init(directory: URL) {
        self.directory = directory
    }

    /// Location of the JSONL file.
    public var fileURL: URL {
        directory.appending(path: "sizes.jsonl")
    }

    /// Loads every snapshot; returns `[]` if the file does not exist.
    /// Throws ``StoreError/corruptLine(file:line:reason:)`` on an undecodable line.
    public func load() throws -> [SizeSnapshot] {
        try file.load()
    }

    /// Appends snapshots while holding ``StoreLock``; `[]` is a no-op.
    public func append(_ snapshots: [SizeSnapshot]) throws {
        guard !snapshots.isEmpty else { return }
        try StoreLock.withExclusiveLock(in: directory) {
            try file.append(snapshots)
        }
    }

    private var file: JSONLinesFile<SizeSnapshot> {
        JSONLinesFile(url: fileURL)
    }
}

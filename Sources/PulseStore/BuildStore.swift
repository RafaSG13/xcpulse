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
        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else {
            return []
        }
        let content = try String(contentsOf: fileURL, encoding: .utf8)
        let decoder = JSONCoding.decoder()
        var records: [BuildRecord] = []
        for (index, line) in content.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
        {
            if line.allSatisfy(\.isWhitespace) { continue }
            do {
                records.append(try decoder.decode(BuildRecord.self, from: Data(line.utf8)))
            } catch {
                throw StoreError.corruptLine(
                    file: fileURL.lastPathComponent,
                    line: index + 1,
                    reason: "\(error)"
                )
            }
        }
        return records
    }

    /// Appends records, one per line. Creates directory and file if needed; `[]` is a no-op.
    public func append(_ records: [BuildRecord]) throws {
        guard !records.isEmpty else { return }
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONCoding.encoder()
        var data = Data()
        for record in records {
            data.append(try encoder.encode(record))
            data.append(0x0A)
        }
        let path = fileURL.path(percentEncoded: false)
        if !fileManager.fileExists(atPath: path) {
            fileManager.createFile(atPath: path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: fileURL)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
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

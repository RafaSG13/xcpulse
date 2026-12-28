//
//  JSONLinesFile.swift
//  xcpulse
//

import Foundation

/// Append-only JSONL file (one JSON object per line).
///
/// Writes are not locked; callers hold ``StoreLock`` when other processes may write too.
public struct JSONLinesFile<Element: Codable & Sendable>: Sendable {
    /// Location of the file.
    public let url: URL

    /// Creates a handle on the file at `url` (created lazily on first append).
    public init(url: URL) {
        self.url = url
    }

    /// Loads every element; returns `[]` if the file does not exist.
    /// Throws ``StoreError/corruptLine(file:line:reason:)`` on an undecodable line.
    public func load() throws -> [Element] {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
            return []
        }
        let content = try String(contentsOf: url, encoding: .utf8)
        let decoder = JSONCoding.decoder()
        var elements: [Element] = []
        for (index, line) in content.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
        {
            if line.allSatisfy(\.isWhitespace) { continue }
            do {
                elements.append(try decoder.decode(Element.self, from: Data(line.utf8)))
            } catch {
                throw StoreError.corruptLine(
                    file: url.lastPathComponent,
                    line: index + 1,
                    reason: "\(error)"
                )
            }
        }
        return elements
    }

    /// Appends elements, one per line. Creates directory and file if needed; `[]` is a no-op.
    public func append(_ elements: [Element]) throws {
        guard !elements.isEmpty else { return }
        let fileManager = FileManager.default
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONCoding.encoder()
        var data = Data()
        for element in elements {
            data.append(try encoder.encode(element))
            data.append(0x0A)
        }
        let path = url.path(percentEncoded: false)
        if !fileManager.fileExists(atPath: path) {
            fileManager.createFile(atPath: path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
    }
}

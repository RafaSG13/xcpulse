//
//  SizeDiff.swift
//  xcpulse
//

import Foundation
import PulseModel

/// Change in size of one component between two snapshots.
public struct ComponentDelta: Sendable, Equatable {
    /// Item name, such as the executable or framework name.
    public var name: String
    /// Category of the item.
    public var kind: ComponentKind
    /// Size in the base snapshot; `nil` if the component is only in head.
    public var base: Int64?
    /// Size in the head snapshot; `nil` if the component is only in base.
    public var head: Int64?
    /// `(head ?? 0) - (base ?? 0)`, in bytes.
    public var delta: Int64 { (head ?? 0) - (base ?? 0) }
}

/// Comparison of two size snapshots.
public struct SizeDiff: Sendable, Equatable {
    /// Older side of the comparison.
    public var base: SizeSnapshot
    /// Newer side of the comparison.
    public var head: SizeSnapshot
    /// Change of the total size, in bytes.
    public var totalDelta: Int64
    /// Components whose size changed, largest absolute change first, then by name.
    public var rows: [ComponentDelta]
}

/// Compares the components of two snapshots, matching them by name and kind.
public func diffSizes(base: SizeSnapshot, head: SizeSnapshot) -> SizeDiff {
    let baseBytes = bytesByComponent(base)
    let headBytes = bytesByComponent(head)

    let rows = Set(baseBytes.keys).union(headBytes.keys)
        .map { key in
            ComponentDelta(
                name: key.name, kind: key.kind, base: baseBytes[key], head: headBytes[key])
        }
        .filter { $0.delta != 0 }
        .sorted {
            ($1.delta.magnitude, $0.name, $0.kind.rawValue)
                < ($0.delta.magnitude, $1.name, $1.kind.rawValue)
        }

    return SizeDiff(
        base: base, head: head, totalDelta: head.totalBytes - base.totalBytes, rows: rows)
}

/// Why a snapshot could not be picked by its id.
public enum SnapshotLookupError: Error, Equatable, CustomStringConvertible {
    case notFound(String)
    case ambiguous(String)

    /// Lowercase human-readable message.
    public var description: String {
        switch self {
        case .notFound(let prefix): "no snapshot matches '\(prefix)'"
        case .ambiguous(let prefix): "'\(prefix)' matches more than one snapshot"
        }
    }
}

/// Unique case-insensitive UUID-prefix match.
public func findSnapshot(
    prefix: String, in snapshots: [SizeSnapshot]
) -> Result<SizeSnapshot, SnapshotLookupError> {
    let wanted = prefix.lowercased()
    let matches = snapshots.filter { $0.id.uuidString.lowercased().hasPrefix(wanted) }
    guard let match = matches.first else { return .failure(.notFound(prefix)) }
    guard matches.count == 1 else { return .failure(.ambiguous(prefix)) }
    return .success(match)
}

/// Why two snapshots cannot be compared.
public enum SnapshotPairError: Error, Equatable, CustomStringConvertible {
    case noMatch
    case needTwo(source: SizeSource, bundleID: String, configuration: String? = nil)
    case differentApps
    case differentSources

    /// Lowercase human-readable message.
    public var description: String {
        switch self {
        case .noMatch:
            "no recorded size matches, run: xcpulse size record PATH"
        case .needTwo(let source, let bundleID, let configuration):
            "need at least two \(source.rawValue) snapshots of \(bundleID)"
                + (configuration.map { " (\($0))" } ?? "")
        case .differentApps:
            "BASE and HEAD belong to different apps"
        case .differentSources:
            "BASE and HEAD come from different sources"
        }
    }
}

/// The two newest snapshots of one app, source and configuration, older first.
///
/// All three are those of the newest snapshot that passes the given filters: sizes of different
/// configurations, such as Debug and Release, say nothing about each other.
public func latestPair(
    in snapshots: [SizeSnapshot], bundleID: String? = nil, source: SizeSource? = nil
) throws(SnapshotPairError) -> (base: SizeSnapshot, head: SizeSnapshot) {
    let filter = SizeQuery(bundleID: bundleID, source: source, limit: 1)
    guard let newest = filter.apply(to: snapshots).first else {
        if let bundleID { throw .needTwo(source: source ?? .manual, bundleID: bundleID) }
        throw .noMatch
    }

    let pair = SizeQuery(bundleID: newest.bundleID, source: newest.source, limit: 2)
        .apply(to: snapshots.filter { $0.configuration == newest.configuration })
    guard pair.count == 2 else {
        throw .needTwo(
            source: newest.source, bundleID: newest.bundleID,
            configuration: newest.configuration)
    }
    return (base: pair[1], head: pair[0])
}

private struct ComponentKey: Hashable {
    let name: String
    let kind: ComponentKind
}

private func bytesByComponent(_ snapshot: SizeSnapshot) -> [ComponentKey: Int64] {
    Dictionary(
        snapshot.components.map { (ComponentKey(name: $0.name, kind: $0.kind), $0.bytes) },
        uniquingKeysWith: +)
}

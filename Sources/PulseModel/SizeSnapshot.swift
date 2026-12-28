//
//  SizeSnapshot.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 28/12/2026.
//

import Foundation

/// Where a size measurement comes from. Snapshots from different sources are never compared.
public enum SizeSource: String, Codable, Sendable, CaseIterable {
    /// Recorded by hand from an .app, .ipa or .xcarchive; reliable.
    case manual
    /// Recorded after a DerivedData build; Debug size, only valid as a trend.
    case build
}

/// Category of a part of an app bundle.
public enum ComponentKind: String, Codable, Sendable, CaseIterable {
    case executable, framework, plugin, resourceBundle, assetCatalog, other
}

/// Size of one part of an app bundle.
public struct SizeComponent: Codable, Sendable, Hashable {
    /// Item name, such as the executable or framework name.
    public var name: String
    /// Category of the item.
    public var kind: ComponentKind
    /// Size in bytes.
    public var bytes: Int64

    /// Creates a component.
    public init(name: String, kind: ComponentKind, bytes: Int64) {
        self.name = name
        self.kind = kind
        self.bytes = bytes
    }
}

/// One size measurement of an app.
public struct SizeSnapshot: Codable, Sendable, Hashable, Identifiable {
    /// Unique identifier of the measurement.
    public var id: UUID
    /// When the measurement was taken.
    public var recordedAt: Date
    /// `CFBundleIdentifier` of the app.
    public var bundleID: String
    /// `CFBundleShortVersionString`, "?" if missing.
    public var version: String
    /// `CFBundleVersion`, "?" if missing.
    public var buildNumber: String
    /// Origin of the measurement.
    public var source: SizeSource
    /// Build configuration such as "Debug-iphonesimulator" for `.build`, `nil` for `.manual`.
    public var configuration: String?
    /// User label (`--label`) for `.manual`.
    public var label: String?
    /// `BuildRecord.id` for `.build`.
    public var buildID: String?
    /// Parts of the app and their sizes.
    public var components: [SizeComponent]

    /// Sum of the sizes of all components, in bytes.
    public var totalBytes: Int64 {
        components.reduce(0) { $0 + $1.bytes }
    }

    /// Creates a snapshot.
    public init(
        id: UUID = UUID(),
        recordedAt: Date,
        bundleID: String,
        version: String,
        buildNumber: String,
        source: SizeSource,
        configuration: String?,
        label: String?,
        buildID: String?,
        components: [SizeComponent]
    ) {
        self.id = id
        self.recordedAt = recordedAt
        self.bundleID = bundleID
        self.version = version
        self.buildNumber = buildNumber
        self.source = source
        self.configuration = configuration
        self.label = label
        self.buildID = buildID
        self.components = components
    }
}

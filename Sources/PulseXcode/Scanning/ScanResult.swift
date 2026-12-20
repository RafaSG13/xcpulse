//
//  ScanResult.swift
//  xcpulse
//

import PulseModel

/// Result of scanning a DerivedData folder.
public struct ScanResult: Sendable, Equatable {
    /// Builds of every project, sorted by `startedAt` ascending.
    public var builds: [BuildRecord]
    /// One `.unreadableManifest` per broken manifest.
    public var problems: [XcodeError]

    public init(builds: [BuildRecord], problems: [XcodeError]) {
        self.builds = builds
        self.problems = problems
    }
}

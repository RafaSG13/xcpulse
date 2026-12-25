//
//  BuildRecord.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 17/12/2026.
//

import Foundation

public struct BuildRecord: Codable, Sendable, Hashable, Identifiable {

    public var id: String  // manifest uniqueIdentifier
    public var project: String  // "Project"
    public var derivedDataFolder: String  // "Project-deibmluuwgwkqqamjqevvepjfklv"
    public var scheme: String
    public var action: BuildAction
    public var startedAt: Date
    public var endedAt: Date
    public var status: BuildStatus
    public var errors: Int
    public var warnings: Int

    public init(
        id: String,
        project: String,
        derivedDataFolder: String,
        scheme: String,
        action: BuildAction,
        startedAt: Date,
        endedAt: Date,
        status: BuildStatus,
        errors: Int,
        warnings: Int
    ) {
        self.id = id
        self.project = project
        self.derivedDataFolder = derivedDataFolder
        self.scheme = scheme
        self.action = action
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.status = status
        self.errors = errors
        self.warnings = warnings
    }

    public var duration: TimeInterval {
        endedAt.timeIntervalSince(startedAt)
    }

    public var isComparableBuild: Bool {
        action == .build && (status == .succeeded || status == .warnings)
    }
}

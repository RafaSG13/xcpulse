//
//  ManifestParser.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 20/12/2026.
//

import Foundation
import PulseModel

/// Reads Xcode's `LogStoreManifest.plist`.
public enum ManifestParser {
    static let buildLogDomain = "Xcode.IDEActivityLogDomainType.BuildLog"

    /// Decodes a LogStoreManifest.plist and returns one record per BuildLog entry, sorted by startedAt ascending.
    ///
    /// Missing `schemeIdentifier-schemeName` → scheme is the title without its first word.
    /// Missing `primaryObservable` → status `.unknown`, errors 0, warnings 0.
    public static func parse(
        _ data: Data,
        project: String,
        derivedDataFolder: String
    ) throws -> [BuildRecord] {
        let file = try PropertyListDecoder().decode(ManifestFile.self, from: data)
        return file.logs.values
            .filter { $0.domainType == buildLogDomain }
            .map { log in
                let observable = log.primaryObservable
                return BuildRecord(
                    id: log.uniqueIdentifier,
                    project: project,
                    derivedDataFolder: derivedDataFolder,
                    scheme: log.schemeName ?? schemeFromTitle(log.title),
                    action: BuildAction(title: log.title),
                    startedAt: Date(timeIntervalSinceReferenceDate: log.timeStartedRecording),
                    endedAt: Date(timeIntervalSinceReferenceDate: log.timeStoppedRecording),
                    status: observable.map { BuildStatus(manifestCode: $0.highLevelStatus) }
                        ?? .unknown,
                    errors: observable?.totalNumberOfErrors ?? 0,
                    warnings: observable?.totalNumberOfWarnings ?? 0
                )
            }
            .sorted { $0.startedAt < $1.startedAt }
    }

    private static func schemeFromTitle(_ title: String) -> String {
        title.split(separator: " ", maxSplits: 1).dropFirst().first.map(String.init) ?? ""
    }
}

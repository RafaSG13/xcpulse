//
//  SizeCommand.swift
//  xcpulse
//

import ArgumentParser
import Foundation
import PulseAnalysis
import PulseFormat
import PulseModel
import PulseStore
import PulseXcode

struct SizeCommand: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "size",
        abstract: "Measure app size.",
        subcommands: [SizeRecord.self, SizeList.self]
    )
}

struct SizeRecord: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "record",
        abstract: "Measure an app and record its size."
    )

    @Argument(help: "Path to an .app, .ipa or .xcarchive.")
    var path: String

    @Option(help: "Text to identify this measurement.")
    var label: String?

    func run() throws {
        let info = try SizeInput.withApp(at: URL(filePath: path).absoluteURL) { app in
            try AppBundleAnalyzer().analyze(appURL: app)
        }
        let snapshot = SizeSnapshot(
            recordedAt: Date(),
            bundleID: info.bundleID,
            version: info.version,
            buildNumber: info.buildNumber,
            source: .manual,
            configuration: nil,
            label: label,
            buildID: nil,
            components: info.components
        )
        try SizeStore(directory: PulseHome.directory()).append([snapshot])
        print(
            "Recorded \(info.bundleID) \(info.version) (\(info.buildNumber)): "
                + "\(formatBytes(snapshot.totalBytes)) [\(shortID(snapshot.id))]"
        )
    }
}

struct SizeList: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "List recorded sizes, newest first."
    )

    @Option(name: .customLong("app"), help: "Only list sizes of this bundle identifier.")
    var bundleID: String?

    @Option(help: "Maximum number of measurements to list.")
    var limit: Int = 20

    func validate() throws {
        guard limit > 0 else {
            throw ValidationError("limit must be greater than 0")
        }
    }

    func run() throws {
        let snapshots = try SizeStore(directory: PulseHome.directory()).load()
        guard !snapshots.isEmpty else {
            print("No sizes recorded yet. Run: xcpulse size record PATH")
            return
        }

        let matches = SizeQuery(bundleID: bundleID, limit: limit).apply(to: snapshots)
        guard !matches.isEmpty else {
            print("No sizes match the given filters.")
            return
        }
        print(sizesTable(matches))
    }
}

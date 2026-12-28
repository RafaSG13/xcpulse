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
        subcommands: [SizeRecord.self, SizeList.self, SizeDiffCommand.self]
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

extension SizeSource: ExpressibleByArgument {}

struct SizeDiffCommand: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "diff",
        abstract: "Show which parts of an app grew or shrank.",
        discussion: """
            Without BASE and HEAD, compares the two newest measurements of the same app, source and
            configuration.
            With them, --app and --source are ignored.
            """
    )

    @Option(name: .customLong("app"), help: "Bundle identifier to compare.")
    var bundleID: String?

    @Option(help: "Origin of the measurements to compare.")
    var source: SizeSource?

    @Option(help: "Maximum number of components to list.")
    var top: Int = 15

    @Argument(help: "Id prefix of the older measurement.")
    var base: String?

    @Argument(help: "Id prefix of the newer measurement.")
    var head: String?

    func validate() throws {
        guard top > 0 else {
            throw ValidationError("top must be greater than 0")
        }
        guard (base == nil) == (head == nil) else {
            throw ValidationError("pass both BASE and HEAD or neither")
        }
    }

    func run() throws {
        let snapshots = try SizeStore(directory: PulseHome.directory()).load()
        let pair = try selectPair(in: snapshots)
        printDiff(diffSizes(base: pair.base, head: pair.head))
    }

    private func selectPair(
        in snapshots: [SizeSnapshot]
    ) throws -> (base: SizeSnapshot, head: SizeSnapshot) {
        guard let base, let head else {
            return try latestPair(in: snapshots, bundleID: bundleID, source: source)
        }
        let older = try findSnapshot(prefix: base, in: snapshots).get()
        let newer = try findSnapshot(prefix: head, in: snapshots).get()
        guard older.bundleID == newer.bundleID else { throw SnapshotPairError.differentApps }
        guard older.source == newer.source else { throw SnapshotPairError.differentSources }
        return (older, newer)
    }

    private func printDiff(_ diff: SizeDiff) {
        let base = diff.base
        let head = diff.head
        print(
            "\(head.bundleID)  \(base.version) (\(base.buildNumber)) → "
                + "\(head.version) (\(head.buildNumber))  [\(head.source.rawValue)]"
        )

        let percent =
            base.totalBytes == 0
            ? "-" : formatPercent(Double(diff.totalDelta) / Double(base.totalBytes) * 100)
        print(
            "Total: \(formatBytes(base.totalBytes)) → \(formatBytes(head.totalBytes)) "
                + "(\(formatByteDelta(diff.totalDelta)), \(percent))"
        )
        print()

        guard !diff.rows.isEmpty else {
            print("No component changed.")
            return
        }
        let rows = diff.rows.prefix(top).map { row in
            [
                row.name,
                row.kind.rawValue,
                row.base.map(formatBytes) ?? "-",
                row.head.map(formatBytes) ?? "-",
                formatByteDelta(row.delta),
            ]
        }
        print(renderTable(headers: ["COMPONENT", "KIND", "BASE", "HEAD", "DELTA"], rows: rows))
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

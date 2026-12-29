//
//  BuildsSync.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 23/12/2026.
//

import ArgumentParser
import Foundation
import PulseModel
import PulseStore
import PulseXcode

struct BuildsSync: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "sync",
        abstract: "Record builds not yet in the history."
    )

    @Option(name: .customLong("derived-data"), help: "DerivedData folder to scan.")
    var derivedData: String?

    func run() throws {
        let root =
            derivedData.map { URL(filePath: $0, directoryHint: .isDirectory) }
            ?? DerivedDataScanner.defaultRoot
        let result = try DerivedDataScanner(root: root).scan()

        for problem in result.problems {
            warn("\(problem)")
        }

        let store = BuildStore(directory: PulseHome.directory())
        let synced = try store.sync(scanned: result.builds)
        let count = synced.added.count
        print("Recorded \(count) new \(count == 1 ? "build" : "builds") (\(synced.total) total).")

        try recordSizes(of: synced.added, derivedDataRoot: root)
    }

    /// Measures the apps written by the new builds; a failed measurement only warns.
    private func recordSizes(of builds: [BuildRecord], derivedDataRoot: URL) throws {
        let measurement = ProductsLocator(derivedDataRoot: derivedDataRoot).measureSizes(of: builds)
        measurement.warnings.forEach(warn)

        guard !measurement.snapshots.isEmpty else { return }
        try SizeStore(directory: PulseHome.directory()).append(measurement.snapshots)
        let count = measurement.snapshots.count
        print("Recorded \(count) app size \(count == 1 ? "snapshot" : "snapshots").")
    }

    private func warn(_ message: String) {
        FileHandle.standardError.write(Data("warning: \(message)\n".utf8))
    }
}

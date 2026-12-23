//
//  BuildsSync.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 23/12/2026.
//

import ArgumentParser
import Foundation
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
            FileHandle.standardError.write(Data("warning: \(problem)\n".utf8))
        }

        let store = BuildStore(directory: PulseHome.directory())
        let synced = try store.sync(scanned: result.builds)
        let count = synced.added.count
        print("Recorded \(count) new \(count == 1 ? "build" : "builds") (\(synced.total) total).")
    }

}

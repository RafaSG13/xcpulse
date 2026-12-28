//
//  BuildsScan.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

import ArgumentParser
import Foundation
import PulseFormat
import PulseXcode

struct BuildsScan: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "scan",
        abstract: "List builds found in DerivedData."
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

        guard !result.builds.isEmpty else {
            print("No builds found in \(root.path(percentEncoded: false)).")
            return
        }
        print(buildsTable(result.builds))
    }
}

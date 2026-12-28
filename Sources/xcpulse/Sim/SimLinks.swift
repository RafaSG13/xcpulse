//
//  SimLinks.swift
//  xcpulse
//

import ArgumentParser
import Foundation
import PulseFormat
import PulseStore

struct SimLinks: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "links",
        abstract: "List the links in config.json."
    )

    func run() throws {
        let directory = PulseHome.directory()
        let links = try PulseConfig.load(from: directory).links
        guard !links.isEmpty else {
            let path = PulseConfig.fileURL(in: directory).absoluteURL.path(percentEncoded: false)
            print("No links. Add them to \(path)")
            return
        }
        let rows = links.sorted { $0.key < $1.key }.map { [$0.key, $0.value] }
        print(renderTable(headers: ["NAME", "URL"], rows: rows))
    }
}

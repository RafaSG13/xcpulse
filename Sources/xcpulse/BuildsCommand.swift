//
//  BuildsCommand.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

import ArgumentParser

struct BuildsCommand: ParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "builds",
        abstract: "Inspect Xcode builds.",
        subcommands: [
            BuildsScan.self,
            BuildsSync.self,
            BuildsList.self,
            BuildsToday.self,
            BuildsStats.self,
            BuildsCompare.self,
        ]
    )
}

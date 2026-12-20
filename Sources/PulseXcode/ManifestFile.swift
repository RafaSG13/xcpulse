//
//  ManifestFile.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 20/12/2026.
//

 struct ManifestFile: Decodable {
    let logs: [String: ManifestLog]
}

struct ManifestLog: Decodable {
    let domainType: String
    let title: String
    let uniqueIdentifier: String
    let timeStartedRecording: Double
    let timeStoppedRecording: Double
    let schemeName: String?
    let primaryObservable: Observable?

    enum CodingKeys: String, CodingKey {
        case domainType, title, uniqueIdentifier
        case timeStartedRecording, timeStoppedRecording, primaryObservable
        case schemeName = "schemeIdentifier-schemeName"
    }
}

struct Observable: Decodable {
    let highLevelStatus: String
    let totalNumberOfErrors: Int
    let totalNumberOfWarnings: Int
}

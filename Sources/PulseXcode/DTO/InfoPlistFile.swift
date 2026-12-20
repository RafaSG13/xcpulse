//
//  InfoPlistFile.swift
//  xcpulse
//

/// Subset of a DerivedData folder's `info.plist` that xcpulse reads.
struct InfoPlistFile: Decodable {
    let workspacePath: String

    enum CodingKeys: String, CodingKey {
        case workspacePath = "WorkspacePath"
    }
}

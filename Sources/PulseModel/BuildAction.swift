//
//  BuildAction.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 17/12/2026.
//

public enum BuildAction: String, Codable, Sendable, CaseIterable {
    case build, clean, other

    public init(title: String) {
        let action = title.split(separator: " ").first?.lowercased()
        switch action {
        case "build": self = .build
        case "clean": self = .clean
        default: self = .other
        }
    }
}

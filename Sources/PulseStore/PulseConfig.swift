//
//  PulseConfig.swift
//  xcpulse
//

import Foundation

/// Errors raised while reading or using ``PulseConfig``.
public enum ConfigError: Error, Equatable, CustomStringConvertible {
    /// The file exists but is not a valid configuration.
    case invalidFile(path: String, reason: String)
    /// The argument is neither a URL nor a link in the config.
    case unknownLink(String, known: [String])
    /// The argument is neither a JSON file nor a push in the config.
    case unknownPush(String, known: [String])
    /// No bundle ID was given and the config has none.
    case missingBundleID

    public var description: String {
        switch self {
        case .invalidFile(let path, let reason):
            "invalid config \(path): \(reason)"
        case .unknownLink(let name, let known):
            "unknown link '\(name)' (\(Self.list(known, plural: "links")))"
        case .unknownPush(let name, let known):
            "unknown push '\(name)' (\(Self.list(known, plural: "pushes")))"
        case .missingBundleID:
            "no bundle ID: pass --bundle-id or set bundleID in config.json"
        }
    }

    private static func list(_ known: [String], plural: String) -> String {
        known.isEmpty ? "no \(plural) in config" : "known: \(known.joined(separator: ", "))"
    }
}

/// User favorites, edited by hand in `config.json`.
public struct PulseConfig: Codable, Sendable, Equatable {
    /// App used when a command gets no explicit bundle ID.
    public var bundleID: String?
    /// URLs by name.
    public var links: [String: String]
    /// Paths of push payloads by name; may start with `~`.
    public var pushes: [String: String]

    /// Creates a configuration.
    public init(
        bundleID: String? = nil,
        links: [String: String] = [:],
        pushes: [String: String] = [:]
    ) {
        self.bundleID = bundleID
        self.links = links
        self.pushes = pushes
    }

    /// Missing keys take their default value.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        bundleID = try container.decodeIfPresent(String.self, forKey: .bundleID)
        links = try container.decodeIfPresent([String: String].self, forKey: .links) ?? [:]
        pushes = try container.decodeIfPresent([String: String].self, forKey: .pushes) ?? [:]
    }

    /// Location of the file inside `directory`.
    public static func fileURL(in directory: URL) -> URL {
        directory.appending(path: "config.json")
    }

    /// Reads `config.json` in `directory`; a missing file is an empty configuration.
    /// Throws ``ConfigError/invalidFile(path:reason:)`` on malformed JSON.
    public static func load(from directory: URL) throws -> PulseConfig {
        let url = fileURL(in: directory)
        let path = url.path(percentEncoded: false)
        guard FileManager.default.fileExists(atPath: path) else { return PulseConfig() }
        let data = try Data(contentsOf: url)
        do {
            return try JSONCoding.decoder().decode(PulseConfig.self, from: data)
        } catch {
            throw ConfigError.invalidFile(path: path, reason: "\(error)")
        }
    }

    /// Returns `arg` if it contains "://", else the link with that name.
    public func resolveLink(_ arg: String) throws(ConfigError) -> String {
        if arg.contains("://") { return arg }
        guard let link = links[arg] else {
            throw .unknownLink(arg, known: links.keys.sorted())
        }
        return link
    }

    /// Returns `arg` if it ends with ".json", else the push with that name; expands `~`.
    public func resolvePush(_ arg: String) throws(ConfigError) -> String {
        if arg.hasSuffix(".json") { return Self.expandingTilde(arg) }
        guard let path = pushes[arg] else {
            throw .unknownPush(arg, known: pushes.keys.sorted())
        }
        return Self.expandingTilde(path)
    }

    /// Returns `explicit`, else the configured bundle ID, else throws ``ConfigError/missingBundleID``.
    public func bundleID(explicit: String?) throws(ConfigError) -> String {
        guard let resolved = explicit ?? bundleID else { throw .missingBundleID }
        return resolved
    }

    private static func expandingTilde(_ path: String) -> String {
        NSString(string: path).expandingTildeInPath
    }
}

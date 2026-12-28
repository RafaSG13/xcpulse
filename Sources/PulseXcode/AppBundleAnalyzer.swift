//
//  AppBundleAnalyzer.swift
//  xcpulse
//

import Foundation
import PulseModel

/// Reads the identity of a flat iOS `.app` bundle and splits its size into parts.
///
/// `@unchecked Sendable`: `FileManager` is not `Sendable`, but its shared instance is documented
/// as safe to use from several threads and the analyzer never sets a delegate.
public struct AppBundleAnalyzer: @unchecked Sendable {
    let fileManager: FileManager

    /// Creates an analyzer.
    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    /// Reads `Info.plist` and adds up the size of every regular file, grouped into components.
    ///
    /// Symbolic links are not counted. Components are sorted by size, largest first, then by name.
    /// Throws `XcodeError.notAnAppBundle` if there is no readable `Info.plist` at the root, and
    /// the underlying file system error if part of the bundle cannot be read.
    public func analyze(appURL: URL) throws -> AppBundleInfo {
        let info = try infoPlist(appURL: appURL)
        return AppBundleInfo(
            bundleID: info.bundleID,
            version: info.version ?? "?",
            buildNumber: info.buildNumber ?? "?",
            executableName: info.executableName,
            components: try components(appURL: appURL, executableName: info.executableName)
        )
    }

    /// Latest modification date among <exec> and <exec>.debug.dylib (used by M5-06).
    ///
    /// Throws `XcodeError.notAnAppBundle` if neither file exists.
    public func executableModificationDate(appURL: URL) throws -> Date {
        let name = try infoPlist(appURL: appURL).executableName
        let dates = [name, "\(name).debug.dylib"].compactMap { file in
            let url = appURL.appending(path: file, directoryHint: .notDirectory)
            let attributes = try? fileManager.attributesOfItem(
                atPath: url.path(percentEncoded: false))
            return attributes?[.modificationDate] as? Date
        }
        guard let latest = dates.max() else { throw notAnAppBundle(appURL) }
        return latest
    }

    private func infoPlist(appURL: URL) throws(XcodeError) -> AppInfoPlistFile {
        let url = appURL.appending(path: "Info.plist", directoryHint: .notDirectory)
        do {
            return try PropertyListDecoder().decode(
                AppInfoPlistFile.self, from: Data(contentsOf: url))
        } catch {
            throw notAnAppBundle(appURL)
        }
    }

    private func notAnAppBundle(_ appURL: URL) -> XcodeError {
        .notAnAppBundle(path: appURL.path(percentEncoded: false))
    }

    private func components(appURL: URL, executableName: String) throws -> [SizeComponent] {
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
        var failure: (any Error)?
        guard
            let enumerator = fileManager.enumerator(
                at: appURL.resolvingSymlinksInPath(),
                includingPropertiesForKeys: keys,
                options: .producesRelativePathURLs,
                errorHandler: { _, error in
                    failure = error
                    return false
                }
            )
        else { throw notAnAppBundle(appURL) }

        var sizes: [ComponentID: Int64] = [:]
        for case let url as URL in enumerator {
            let values = try url.resourceValues(forKeys: Set(keys))
            // A symbolic link is not a regular file, so links are skipped here.
            guard values.isRegularFile == true else { continue }
            let id = componentID(relativePath: url.relativePath, executableName: executableName)
            sizes[id, default: 0] += Int64(values.fileSize ?? 0)
        }
        if let failure { throw failure }

        return
            sizes
            .filter { $0.key.kind != .other || $0.value > 0 }
            .map { SizeComponent(name: $0.key.name, kind: $0.key.kind, bytes: $0.value) }
            .sorted { ($1.bytes, $0.name) < ($0.bytes, $1.name) }
    }

    /// Component that the file at `relativePath`, relative to the bundle root, belongs to.
    private func componentID(relativePath: String, executableName: String) -> ComponentID {
        let path = relativePath.split(separator: "/")
        let top = path[0]

        if path.count == 1 {
            if top == executableName || top == "\(executableName).debug.dylib" {
                return ComponentID(name: executableName, kind: .executable)
            }
            if top == "Assets.car" {
                return ComponentID(name: "Assets.car", kind: .assetCatalog)
            }
        } else if top == "Frameworks" {
            return ComponentID(name: String(path[1]), kind: .framework)
        } else if top == "PlugIns" || top == "Extensions" {
            return ComponentID(name: String(path[1]), kind: .plugin)
        } else if top.hasSuffix(".bundle") {
            return ComponentID(name: String(top), kind: .resourceBundle)
        }
        return ComponentID(name: "Other", kind: .other)
    }
}

private struct ComponentID: Hashable {
    let name: String
    let kind: ComponentKind
}

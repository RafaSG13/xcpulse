//
//  DerivedDataScanner.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 20/12/2026.
//

import Foundation
import PulseModel

/// Reads the build manifests of every project in a DerivedData folder.
///
/// `@unchecked Sendable`: `FileManager` is not `Sendable`, but its shared instance is documented
/// as safe to use from several threads and the scanner never sets a delegate.
public struct DerivedDataScanner: @unchecked Sendable {

    /// `~/Library/Developer/Xcode/DerivedData`
    public static var defaultRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Developer/Xcode/DerivedData", directoryHint: .isDirectory)
    }

    /// Where Xcode keeps the build manifest inside each folder of DerivedData.
    private static let manifestSubpath = "Logs/Build/LogStoreManifest.plist"

    /// Whether `path` is the build manifest of a project, which Xcode rewrites after each build.
    public static func isBuildManifest(_ path: String) -> Bool {
        path.hasSuffix("/" + manifestSubpath)
    }

    let root: URL
    let fileManager: FileManager

    /// Creates a scanner for the DerivedData folder at `root`.
    public init(root: URL, fileManager: FileManager = .default) {
        self.root = root
        self.fileManager = fileManager
    }

    /// Reads `Logs/Build/LogStoreManifest.plist` of every folder in `root`.
    ///
    /// Folders without a manifest (shared caches like `ModuleCache.noindex`) are ignored silently;
    /// a manifest that cannot be read is reported in `problems` and the scan goes on.
    /// Throws `.derivedDataNotFound` if `root` cannot be listed.
    public func scan() throws(XcodeError) -> ScanResult {
        let folders: [URL]
        do {
            folders = try fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            )
        } catch {
            throw .derivedDataNotFound(path: root.path(percentEncoded: false))
        }

        var builds: [BuildRecord] = []
        var problems: [XcodeError] = []

        for folder in folders.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let manifestURL =
                folder
                .appending(path: Self.manifestSubpath, directoryHint: .notDirectory)
            let manifestPath = manifestURL.path(percentEncoded: false)
            guard fileManager.fileExists(atPath: manifestPath) else { continue }

            do {
                let data = try Data(contentsOf: manifestURL)
                builds += try ManifestParser.parse(
                    data,
                    project: projectName(forFolder: folder),
                    derivedDataFolder: folder.lastPathComponent
                )
            } catch {
                problems.append(
                    .unreadableManifest(path: manifestPath, reason: String(describing: error))
                )
            }
        }

        builds.sort { ($0.startedAt, $0.id) < ($1.startedAt, $1.id) }
        return ScanResult(builds: builds, problems: problems)
    }

    /// Project display name for a DerivedData folder: the `WorkspacePath` of its `info.plist`
    /// without extension, else the folder name without its last `-hash`.
    public func projectName(forFolder folder: URL) -> String {
        let plistURL = folder.appending(path: "info.plist", directoryHint: .notDirectory)

        if let data = try? Data(contentsOf: plistURL),
            let info = try? PropertyListDecoder().decode(InfoPlistFile.self, from: data)
        {
            let name = URL(filePath: info.workspacePath).deletingPathExtension().lastPathComponent
            if !name.isEmpty { return name }
        }

        return fallbackName(from: folder)
    }

    private func fallbackName(from folder: URL) -> String {
        let folderName = folder.lastPathComponent
        guard let dash = folderName.lastIndex(of: "-"), dash != folderName.startIndex else {
            return folderName
        }
        return String(folderName[..<dash])
    }
}

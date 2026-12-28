//
//  ProductsLocator.swift
//  xcpulse
//

import Foundation
import PulseModel

/// An iOS app found in the products of a DerivedData folder.
public struct BuiltApp: Sendable, Equatable {
    /// Products folder holding the app, such as "Debug-iphonesimulator".
    public var configuration: String
    /// Location of the `.app`.
    public var appURL: URL
}

/// Finds the iOS apps that a build wrote.
public struct ProductsLocator: Sendable {
    /// Seconds of slack on both ends of the build window.
    private static let tolerance: TimeInterval = 5

    private let derivedDataRoot: URL
    private let analyzer: AppBundleAnalyzer

    /// Creates a locator for the DerivedData folder at `derivedDataRoot`.
    public init(derivedDataRoot: URL, analyzer: AppBundleAnalyzer = AppBundleAnalyzer()) {
        self.derivedDataRoot = derivedDataRoot
        self.analyzer = analyzer
    }

    /// Apps whose executable was written during the build window (±5 s); [] if Products is missing.
    ///
    /// Only iOS device and simulator products are searched. An `.app` without a readable
    /// `Info.plist` or executable is skipped. Throws if a products folder cannot be listed.
    public func appsBuilt(by record: BuildRecord) throws -> [BuiltApp] {
        let fileManager = analyzer.fileManager
        let products = derivedDataRoot.appending(
            path: "\(record.derivedDataFolder)/Build/Products", directoryHint: .isDirectory)
        let productsPath = products.path(percentEncoded: false)
        guard fileManager.fileExists(atPath: productsPath) else { return [] }

        let window =
            record.startedAt.addingTimeInterval(
                -Self.tolerance)...record.endedAt
            .addingTimeInterval(Self.tolerance)

        var apps: [BuiltApp] = []
        for configuration in try fileManager.contentsOfDirectory(atPath: productsPath).sorted()
        where configuration.hasSuffix("-iphonesimulator") || configuration.hasSuffix("-iphoneos") {
            let folder = products.appending(path: configuration, directoryHint: .isDirectory)
            let names = try fileManager.contentsOfDirectory(
                atPath: folder.path(percentEncoded: false))
            for name in names.sorted() where name.hasSuffix(".app") {
                let appURL = folder.appending(path: name, directoryHint: .isDirectory)
                guard
                    let written = try? analyzer.executableModificationDate(appURL: appURL),
                    window.contains(written)
                else { continue }
                apps.append(BuiltApp(configuration: configuration, appURL: appURL))
            }
        }
        return apps
    }
}

import Foundation
import PulseModel
import Testing

@testable import PulseXcode

struct AppBundleAnalyzerTests {
    private let analyzer = AppBundleAnalyzer()

    @Test func splitsSizeIntoComponentsLargestFirst() throws {
        let app = try makeApp()
        defer { try? FileManager.default.removeItem(at: app) }

        let components = try analyzer.analyze(appURL: app).components

        let expected = try expectedComponents(app)

        #expect(components == expected)
    }

    @Test func readsIdentityFromInfoPlist() throws {
        let app = try makeApp()
        defer { try? FileManager.default.removeItem(at: app) }

        let info = try analyzer.analyze(appURL: app)

        #expect(info.bundleID == "com.example.demo")
        #expect(info.version == "1.2.0")
        #expect(info.buildNumber == "42")
        #expect(info.executableName == "Demo")
    }

    @Test func usesPlaceholderForMissingVersions() throws {
        let app = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: app) }
        try writeInfoPlist(
            ["CFBundleIdentifier": "com.example.demo", "CFBundleExecutable": "Demo"],
            in: app
        )

        let info = try analyzer.analyze(appURL: app)

        #expect(info.version == "?")
        #expect(info.buildNumber == "?")
    }

    @Test func ignoresSymbolicLinks() throws {
        let app = try makeApp()
        defer { try? FileManager.default.removeItem(at: app) }
        try FileManager.default.createSymbolicLink(
            at: app.appending(path: "Link.dylib"),
            withDestinationURL: app.appending(path: "Demo.debug.dylib")
        )
        try FileManager.default.createSymbolicLink(
            at: app.appending(path: "Frameworks/B.framework"),
            withDestinationURL: app.appending(path: "Frameworks/A.framework")
        )

        let components = try analyzer.analyze(appURL: app).components

        let expected = try expectedComponents(app)

        #expect(components == expected)
    }

    @Test func followsSymbolicLinkToTheBundleItself() throws {
        let app = try makeApp()
        let link = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer {
            try? FileManager.default.removeItem(at: link)
            try? FileManager.default.removeItem(at: app)
        }
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: app)

        let components = try analyzer.analyze(appURL: link).components

        let expected = try expectedComponents(app)

        #expect(components == expected)
    }

    @Test func rejectsDirectoryWithoutInfoPlist() throws {
        let app = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: app) }

        #expect(throws: XcodeError.notAnAppBundle(path: app.path(percentEncoded: false))) {
            try analyzer.analyze(appURL: app)
        }
    }

    @Test(arguments: ["Demo", "Demo.debug.dylib"])
    func returnsNewestExecutableModificationDate(newest: String) throws {
        let app = try makeApp()
        defer { try? FileManager.default.removeItem(at: app) }
        let old = Date(timeIntervalSince1970: 1_000_000)
        let new = Date(timeIntervalSince1970: 2_000_000)
        for file in ["Demo", "Demo.debug.dylib"] {
            try FileManager.default.setAttributes(
                [.modificationDate: file == newest ? new : old],
                ofItemAtPath: app.appending(path: file).path(percentEncoded: false)
            )
        }

        #expect(try analyzer.executableModificationDate(appURL: app) == new)
    }

    private func expectedComponents(_ app: URL) throws -> [SizeComponent] {
        let plistPath = app.appending(path: "Info.plist").path(percentEncoded: false)
        let attributes = try FileManager.default.attributesOfItem(atPath: plistPath)
        let plistSize = try #require(attributes[.size] as? Int64)
        return [
            SizeComponent(name: "Demo", kind: .executable, bytes: 6000),
            SizeComponent(name: "A.framework", kind: .framework, bytes: 3100),
            SizeComponent(name: "Assets.car", kind: .assetCatalog, bytes: 2000),
            SizeComponent(name: "W.appex", kind: .plugin, bytes: 700),
            SizeComponent(name: "R.bundle", kind: .resourceBundle, bytes: 400),
            SizeComponent(name: "Other", kind: .other, bytes: 50 + plistSize),
        ]
    }

    private func makeDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func writeInfoPlist(_ plist: [String: String], in app: URL) throws {
        let data = try PropertyListSerialization.data(
            fromPropertyList: plist, format: .binary, options: 0)
        try data.write(to: app.appending(path: "Info.plist"))
    }

    private func makeApp() throws -> URL {
        let app = try makeDirectory()
        try writeInfoPlist(
            [
                "CFBundleIdentifier": "com.example.demo",
                "CFBundleExecutable": "Demo",
                "CFBundleShortVersionString": "1.2.0",
                "CFBundleVersion": "42",
            ],
            in: app
        )
        let files = [
            "Demo": 1000,
            "Demo.debug.dylib": 5000,
            "Frameworks/A.framework/A": 3000,
            "Frameworks/A.framework/Info.plist": 100,
            "PlugIns/W.appex/W": 700,
            "R.bundle/img.png": 400,
            "Assets.car": 2000,
            "Base.lproj/Main.storyboardc/x": 50,
        ]
        for (path, size) in files {
            let url = app.appending(path: path)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Data(repeating: 0, count: size).write(to: url)
        }
        return app
    }
}

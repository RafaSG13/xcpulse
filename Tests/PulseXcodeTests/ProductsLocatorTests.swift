import Foundation
import PulseModel
import Testing

@testable import PulseXcode

struct ProductsLocatorTests {
    private let startedAt = Date(timeIntervalSince1970: 1_700_000_000)
    private let endedAt = Date(timeIntervalSince1970: 1_700_000_100)

    private var record: BuildRecord {
        BuildRecord(
            id: "a", project: "Demo", derivedDataFolder: "Demo-x", scheme: "Demo", action: .build,
            startedAt: startedAt, endedAt: endedAt, status: .succeeded, errors: 0, warnings: 0)
    }

    @Test(arguments: ["Debug-iphonesimulator", "Release-iphoneos"])
    func findsAppWrittenDuringTheBuild(configuration: String) throws {
        let root = makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let written = endedAt.addingTimeInterval(-1)
        let app = try makeApp(in: root, configuration: configuration, executable: written)

        let apps = try ProductsLocator(derivedDataRoot: root).appsBuilt(by: record)

        #expect(apps == [BuiltApp(configuration: configuration, appURL: app)])
    }

    @Test(arguments: [(-6.0, 0), (-5, 1), (105, 1), (106, 0)])
    func allowsFiveSecondsAroundTheBuild(offset: Double, expected: Int) throws {
        let root = makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try makeApp(in: root, executable: startedAt.addingTimeInterval(offset))

        let apps = try ProductsLocator(derivedDataRoot: root).appsBuilt(by: record)

        #expect(apps.count == expected)
    }

    @Test func usesTheNewerDebugDylib() throws {
        let root = makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try makeApp(
            in: root, executable: startedAt.addingTimeInterval(-60),
            dylib: endedAt.addingTimeInterval(-1))

        #expect(try ProductsLocator(derivedDataRoot: root).appsBuilt(by: record).count == 1)
    }

    @Test func ignoresOtherPlatforms() throws {
        let root = makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try makeApp(in: root, configuration: "Debug", executable: endedAt)

        #expect(try ProductsLocator(derivedDataRoot: root).appsBuilt(by: record).isEmpty)
    }

    @Test func skipsBrokenAppsAndKeepsTheRest() throws {
        let root = makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let app = try makeApp(in: root, executable: endedAt)
        try FileManager.default.createDirectory(
            at: app.deletingLastPathComponent().appending(path: "Broken.app"),
            withIntermediateDirectories: true)

        let apps = try ProductsLocator(derivedDataRoot: root).appsBuilt(by: record)

        #expect(apps.map(\.appURL) == [app])
    }

    @Test func returnsNothingWithoutProducts() throws {
        #expect(try ProductsLocator(derivedDataRoot: makeRoot()).appsBuilt(by: record).isEmpty)
    }

    private func makeRoot() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    }

    @discardableResult
    private func makeApp(
        in root: URL, configuration: String = "Debug-iphonesimulator", executable: Date,
        dylib: Date? = nil
    ) throws -> URL {
        let app = root.appending(
            path: "Demo-x/Build/Products/\(configuration)/Demo.app", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
        let plist = ["CFBundleIdentifier": "com.example.demo", "CFBundleExecutable": "Demo"]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0)
            .write(to: app.appending(path: "Info.plist"))

        var files = ["Demo": executable]
        files["Demo.debug.dylib"] = dylib
        for (name, date) in files {
            let url = app.appending(path: name)
            try Data().write(to: url)
            try FileManager.default.setAttributes(
                [.modificationDate: date], ofItemAtPath: url.path(percentEncoded: false))
        }
        return app
    }
}

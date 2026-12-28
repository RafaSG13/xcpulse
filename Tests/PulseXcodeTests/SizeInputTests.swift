import Foundation
import PulseSystem
import Testing

@testable import PulseXcode

struct SizeInputTests {
    @Test func passesAppThroughUnchanged() throws {
        let app = URL(filePath: "/nowhere/Demo.app", directoryHint: .isDirectory)

        let received = try SizeInput.withApp(at: app) { $0 }

        #expect(received == app)
    }

    @Test func findsAppInsideArchive() throws {
        let root = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let archive = root.appending(path: "X.xcarchive")
        try createDirectory(archive.appending(path: "Products/Applications/Demo.app"))

        let received = try SizeInput.withApp(at: archive) { $0 }

        #expect(
            received
                == archive.appending(
                    path: "Products/Applications/Demo.app", directoryHint: .isDirectory))
    }

    @Test func unzipsIpaAndRemovesTemporaryFilesAfterwards() throws {
        let root = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let ipa = try makeIpa(apps: ["Demo.app"], in: root)

        let app = try SizeInput.withApp(at: ipa) { app in
            #expect(FileManager.default.fileExists(atPath: app.appending(path: "Demo").path))
            return app
        }

        #expect(app.pathComponents.suffix(2) == ["Payload", "Demo.app"])
        #expect(!FileManager.default.fileExists(atPath: temporaryRoot(of: app).path))
    }

    @Test func removesTemporaryFilesWhenBodyThrows() throws {
        let root = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let ipa = try makeIpa(apps: ["Demo.app"], in: root)
        var received: URL?

        #expect(throws: CancellationError.self) {
            try SizeInput.withApp(at: ipa) { app in
                received = app
                throw CancellationError()
            }
        }

        let app = try #require(received)
        #expect(!FileManager.default.fileExists(atPath: temporaryRoot(of: app).path))
    }

    @Test func rejectsIpaThatIsNotAZip() throws {
        let root = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let ipa = root.appending(path: "broken.ipa")
        try Data("not a zip".utf8).write(to: ipa)

        let error = #expect(throws: XcodeError.self) {
            try SizeInput.withApp(at: ipa) { $0 }
        }

        guard case .unzipFailed(let path, let reason) = error else {
            Issue.record("expected unzipFailed, got \(String(describing: error))")
            return
        }
        #expect(path == ipa.path(percentEncoded: false))
        #expect(!reason.isEmpty)
    }

    @Test func rejectsArchiveWithoutApp() throws {
        let root = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let archive = root.appending(path: "X.xcarchive")
        try createDirectory(archive)

        #expect(throws: XcodeError.appNotFound(path: archive.path(percentEncoded: false))) {
            try SizeInput.withApp(at: archive) { $0 }
        }
    }

    @Test func rejectsIpaWithTwoApps() throws {
        let root = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let ipa = try makeIpa(apps: ["Demo.app", "Other.app"], in: root)

        #expect(throws: XcodeError.multipleApps(path: ipa.path(percentEncoded: false))) {
            try SizeInput.withApp(at: ipa) { $0 }
        }
    }

    @Test func rejectsOtherExtensions() {
        let zip = URL(filePath: "/nowhere/x.zip")

        #expect(throws: XcodeError.unsupportedInput(path: "/nowhere/x.zip")) {
            try SizeInput.withApp(at: zip) { $0 }
        }
    }

    /// The `xcpulse-<UUID>` folder that held `<tmp>/Payload/<App>.app`.
    private func temporaryRoot(of app: URL) -> URL {
        app.deletingLastPathComponent().deletingLastPathComponent()
    }

    private func makeDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try createDirectory(url)
        return url
    }

    private func createDirectory(_ url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    private func makeIpa(apps: [String], in root: URL) throws -> URL {
        let payload = root.appending(path: "Payload", directoryHint: .isDirectory)
        for app in apps {
            let url = payload.appending(path: app, directoryHint: .isDirectory)
            try createDirectory(url)
            try Data("binary".utf8).write(to: url.appending(path: "Demo"))
        }
        let ipa = root.appending(path: "x.ipa")
        let result = try ProcessRunner().run(
            "/usr/bin/ditto",
            [
                "-c", "-k", "--keepParent",
                payload.path(percentEncoded: false), ipa.path(percentEncoded: false),
            ]
        )
        try #require(result.status == 0)
        return ipa
    }
}

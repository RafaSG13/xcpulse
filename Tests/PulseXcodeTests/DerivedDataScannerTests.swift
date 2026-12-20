import Foundation
import Testing

@testable import PulseXcode

@Suite("DerivedDataScanner")
struct DerivedDataScannerTests {
    static let fixtureRoot = Bundle.module.resourceURL!.appending(path: "Fixtures/DerivedData")

    let scanner = DerivedDataScanner(root: fixtureRoot)

    @Test("el fixture completo devuelve 4 builds ordenados y 1 problema")
    func fullFixture() throws {
        let result = try scanner.scan()
        #expect(
            result.builds.map(\.id) == [
                "AAAAAAAA-0000-0000-0000-000000000001",
                "AAAAAAAA-0000-0000-0000-000000000002",
                "AAAAAAAA-0000-0000-0000-000000000003",
                "AAAAAAAA-0000-0000-0000-000000000004",
            ])
        #expect(result.problems.count == 1)
        guard case .unreadableManifest(let path, _) = try #require(result.problems.first) else {
            Issue.record("expected .unreadableManifest")
            return
        }
        #expect(
            path.hasSuffix("Broken-aaaaaaaaaaaaaaaaaaaaaaaaaaaa/Logs/Build/LogStoreManifest.plist"))
    }

    @Test("el proyecto sale del WorkspacePath")
    func projectFromWorkspace() throws {
        let demo = try #require(scanner.scan().builds.first)
        #expect(demo.project == "Demo")
    }

    @Test("sin info.plist el proyecto sale del nombre de la carpeta")
    func projectFromFolder() throws {
        let other = try #require(scanner.scan().builds.last)
        #expect(other.project == "Other")
        #expect(other.derivedDataFolder == "Other-zyxwvutsrqponmlkjihgfedcba")
    }

    @Test("el nombre de carpeta solo pierde el último guion", arguments: [
        ("Plain", "Plain"),
        ("My-App-abcdef", "My-App"),
        ("-abc", "-abc"),
    ])
    func folderNames(folder: String, expected: String) {
        let url = URL(filePath: "/tmp/\(folder)")
        #expect(scanner.projectName(forFolder: url) == expected)
    }

    @Test("una raíz inexistente lanza derivedDataNotFound")
    func missingRoot() {
        let root = URL(filePath: "/tmp/does-not-exist-\(UUID().uuidString)")
        #expect(throws: XcodeError.derivedDataNotFound(path: root.path(percentEncoded: false))) {
            try DerivedDataScanner(root: root).scan()
        }
    }

    @Test("una raíz con espacios en la ruta se lee")
    func rootWithSpaces() throws {
        let tmp = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let root = tmp.appending(path: "derived data")
        let source = Self.fixtureRoot.appending(path: "Other-zyxwvutsrqponmlkjihgfedcba")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: source, to: root.appending(path: "Other-zyxwvutsrqponmlkjihgfedcba"))

        let result = try DerivedDataScanner(root: root).scan()
        #expect(result.builds.map(\.id) == ["AAAAAAAA-0000-0000-0000-000000000004"])
        #expect(result.problems.isEmpty)
    }
}

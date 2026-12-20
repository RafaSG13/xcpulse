import Foundation
import PulseModel
import Testing

@testable import PulseXcode

@Suite("ManifestParser")
struct ManifestParserTests {
    static let folder = "Demo-abcdefghijklmnopqrstuvwxyzab"

    func fixtureData() throws -> Data {
        let url = Bundle.module.resourceURL!.appending(
            path: "Fixtures/DerivedData/\(Self.folder)/Logs/Build/LogStoreManifest.plist"
        )
        return try Data(contentsOf: url)
    }

    func parseFixture() throws -> [BuildRecord] {
        try ManifestParser.parse(fixtureData(), project: "Demo", derivedDataFolder: Self.folder)
    }

    @Test("el fixture devuelve 3 records de BuildLog ordenados por startedAt")
    func fixtureRecords() throws {
        let records = try parseFixture()
        #expect(
            records.map(\.id) == [
                "AAAAAAAA-0000-0000-0000-000000000001",
                "AAAAAAAA-0000-0000-0000-000000000002",
                "AAAAAAAA-0000-0000-0000-000000000003",
            ])
    }

    @Test("el primer record mapea scheme, acción, estado, warnings y fechas")
    func firstRecord() throws {
        let record = try #require(parseFixture().first)
        #expect(record.project == "Demo")
        #expect(record.derivedDataFolder == Self.folder)
        #expect(record.scheme == "DemoApp")
        #expect(record.action == .build)
        #expect(record.status == .warnings)
        #expect(record.errors == 0)
        #expect(record.warnings == 12)
        #expect(record.duration == 60.5)
        #expect(record.startedAt == Date(timeIntervalSinceReferenceDate: 818_683_100))
    }

    @Test("sin scheme, se deduce del título")
    func schemeFromTitle() throws {
        let record = try #require(parseFixture().last)
        #expect(record.scheme == "DemoApp")
        #expect(record.action == .clean)
    }

    @Test("datos inválidos lanzan")
    func invalidData() {
        #expect(throws: (any Error).self) {
            try ManifestParser.parse(Data("not a plist".utf8), project: "Demo", derivedDataFolder: Self.folder)
        }
    }

    @Test("sin logs devuelve un array vacío")
    func emptyLogs() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <plist version="1.0"><dict><key>logs</key><dict/></dict></plist>
            """
        let records = try ManifestParser.parse(Data(xml.utf8), project: "Demo", derivedDataFolder: Self.folder)
        #expect(records.isEmpty)
    }
}

import Foundation
import PulseModel
import Testing

@testable import PulseFormat

@Suite("Format")
struct FormatTests {
    @Test(
        "formatDuration redondea y formatea",
        arguments: [
            (0.0, "0s"),
            (59.4, "59s"),
            (59.5, "1m 00s"),
            (60.5, "1m 01s"),
            (245.0, "4m 05s"),
            (3600.0, "1h 00m"),
            (3725.0, "1h 02m"),
            (-3.0, "0s"),
        ]
    )
    func formatDurationCases(seconds: TimeInterval, expected: String) {
        #expect(formatDuration(seconds) == expected)
    }

    @Test(arguments: [(29.0, "+29.0%"), (-3.4, "-3.4%"), (0.0, "+0.0%")])
    func formatPercentSigned(value: Double, expected: String) {
        #expect(formatPercent(value) == expected)
    }

    @Test("renderTable alinea columnas y recorta espacios finales")
    func renderTableAligns() {
        let table = renderTable(headers: ["A", "BB"], rows: [["xxx", "y"], ["z", ""]])
        #expect(table == "A    BB\nxxx  y\nz")
    }

    @Test("buildsTable reproduce la salida del fixture en UTC")
    func buildsTableFixture() throws {
        let utc = try #require(TimeZone(identifier: "UTC"))
        let records = [
            record("2026-12-11T11:58:00Z", 61, "Demo", "DemoApp", .build, .warnings, 0, 12),
            record("2026-12-11T13:53:00Z", 245, "Demo", "DemoApp", .build, .succeeded, 0, 0),
            record("2026-12-11T13:58:00Z", 2, "Demo", "DemoApp", .clean, .succeeded, 0, 0),
            record("2026-12-11T16:40:00Z", 30, "Other", "OtherKit", .build, .failed, 2, 1),
        ]

        let expected = """
            DATE              PROJECT  SCHEME    ACTION  DURATION  STATUS     ERRORS  WARNINGS
            2026-12-11 11:58  Demo     DemoApp   build   1m 01s    warnings   0       12
            2026-12-11 13:53  Demo     DemoApp   build   4m 05s    succeeded  0       0
            2026-12-11 13:58  Demo     DemoApp   clean   2s        succeeded  0       0
            2026-12-11 16:40  Other    OtherKit  build   30s       failed     2       1
            """
        #expect(buildsTable(records, timeZone: utc) == expected)
    }

    private func record(
        _ start: String,
        _ duration: TimeInterval,
        _ project: String,
        _ scheme: String,
        _ action: BuildAction,
        _ status: BuildStatus,
        _ errors: Int,
        _ warnings: Int
    ) -> BuildRecord {
        let startedAt = try! Date(start, strategy: .iso8601)
        return BuildRecord(
            id: UUID().uuidString,
            project: project,
            derivedDataFolder: "\(project)-x",
            scheme: scheme,
            action: action,
            startedAt: startedAt,
            endedAt: startedAt.addingTimeInterval(duration),
            status: status,
            errors: errors,
            warnings: warnings
        )
    }
}

struct ByteFormatTests {
    @Test(arguments: [
        (Int64(0), "0 B"),
        (999, "999 B"),
        (1000, "1.0 KB"),
        (1_234_567, "1.2 MB"),
        (2_500_000_000, "2.50 GB"),
    ])
    func formatsDecimalUnits(bytes: Int64, expected: String) {
        #expect(formatBytes(bytes) == expected)
    }

    @Test(arguments: [
        (-3.0, "0s"), (45, "45s"), (59.5, "1m"), (1390, "23m"), (3599.5, "1h 00m"),
        (3900, "1h 05m"),
    ])
    func formatsShortDurations(seconds: TimeInterval, expected: String) {
        #expect(formatDurationShort(seconds) == expected)
    }

    @Test(arguments: [(Int64(1500), "+1.5 KB"), (-1500, "-1.5 KB"), (0, "0 B")])
    func formatsSignedDeltas(bytes: Int64, expected: String) {
        #expect(formatByteDelta(bytes) == expected)
    }

    @Test func rendersSizesWithShortIDAndDashesForMissingValues() throws {
        let id = try #require(UUID(uuidString: "ABCDEF12-0000-0000-0000-000000000000"))
        let snapshot = SizeSnapshot(
            id: id, recordedAt: Date(timeIntervalSince1970: 0), bundleID: "com.example.demo",
            version: "1.2.0", buildNumber: "42", source: .manual, configuration: nil, label: nil,
            buildID: nil, components: [SizeComponent(name: "Demo", kind: .executable, bytes: 6000)])

        let rows = sizesTable([snapshot], timeZone: .gmt)
            .split(separator: "\n")
            .map { $0.split(separator: " ", omittingEmptySubsequences: true).map(String.init) }

        #expect(
            rows.last == [
                "abcdef12", "1970-01-01", "00:00", "com.example.demo", "1.2.0", "manual", "-", "-",
                "6.0", "KB",
            ])
    }
}

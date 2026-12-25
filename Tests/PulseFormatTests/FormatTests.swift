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

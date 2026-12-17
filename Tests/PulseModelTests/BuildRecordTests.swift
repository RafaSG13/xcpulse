import Foundation
import Testing

@testable import PulseModel

@Suite("BuildRecord")
struct BuildRecordTests {
    @Test(
        "BuildAction se deduce de la primera palabra del título",
        arguments: [
            ("Build ZaraApp", BuildAction.build),
            ("Clean ZaraApp", BuildAction.clean),
            ("build X", BuildAction.build),
            ("Archive ZaraApp", BuildAction.other),
            ("", BuildAction.other),
        ]
    )
    func actionFromTitle(title: String, expected: BuildAction) {
        #expect(BuildAction(title: title) == expected)
    }

    @Test(
        "BuildStatus se deduce de la letra del manifest",
        arguments: [
            ("S", BuildStatus.succeeded),
            ("W", BuildStatus.warnings),
            ("E", BuildStatus.failed),
            ("C", BuildStatus.cancelled),
            ("Z", BuildStatus.unknown),
        ]
    )
    func statusFromManifestCode(code: String, expected: BuildStatus) {
        #expect(BuildStatus(manifestCode: code) == expected)
    }

    @Test("duration es endedAt - startedAt en segundos")
    func duration() {
        let record = BuildRecord(
            id: "id",
            project: "Zara",
            derivedDataFolder: "Zara-deibmluuwgwkqqamjqevvepjfklv",
            scheme: "ZaraApp",
            action: .build,
            startedAt: Date(timeIntervalSinceReferenceDate: 100),
            endedAt: Date(timeIntervalSinceReferenceDate: 160.5),
            status: .succeeded,
            errors: 0,
            warnings: 0
        )
        #expect(record.duration == 60.5)
    }
}

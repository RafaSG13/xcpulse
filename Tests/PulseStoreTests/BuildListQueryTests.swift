import Foundation
import PulseModel
import Testing

@testable import PulseStore

@Suite("BuildListQuery")
struct BuildListQueryTests {
    private func record(
        _ id: String, project: String = "Demo", scheme: String = "Demo", at seconds: Double
    ) -> BuildRecord {
        BuildRecord(
            id: id, project: project, derivedDataFolder: "\(project)-abc", scheme: scheme,
            action: .build, startedAt: Date(timeIntervalSince1970: seconds),
            endedAt: Date(timeIntervalSince1970: seconds + 10), status: .succeeded,
            errors: 0, warnings: 0)
    }

    @Test("devuelve los más recientes primero y respeta el límite")
    func newestFirstWithLimit() {
        let records = [record("a", at: 1), record("b", at: 3), record("c", at: 2)]
        let result = BuildListQuery(limit: 2).apply(to: records)
        #expect(result.map(\.id) == ["b", "c"])
    }

    @Test("límite mayor que el número de registros")
    func limitLargerThanCount() {
        let result = BuildListQuery(limit: 50).apply(to: [record("a", at: 1)])
        #expect(result.map(\.id) == ["a"])
    }

    @Test("filtra por proyecto y scheme sin distinguir mayúsculas")
    func filters() {
        let records = [
            record("a", project: "App", scheme: "Debug", at: 1),
            record("b", project: "App", scheme: "Release", at: 2),
            record("c", project: "Other", scheme: "Debug", at: 3),
        ]
        #expect(BuildListQuery(limit: 10, project: "app").apply(to: records).map(\.id) == ["b", "a"])
        #expect(BuildListQuery(limit: 10, scheme: "DEBUG").apply(to: records).map(\.id) == ["c", "a"])
        #expect(
            BuildListQuery(limit: 10, project: "App", scheme: "Debug").apply(to: records).map(\.id)
                == ["a"])
    }

    @Test("sin coincidencias devuelve vacío")
    func noMatch() {
        #expect(BuildListQuery(limit: 10, project: "Nope").apply(to: [record("a", at: 1)]).isEmpty)
    }
}

import Foundation
import PulseModel
import Testing

@testable import PulseAnalysis

@Suite("BuildQuery")
struct BuildQueryTests {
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
        let result = BuildQuery(limit: 2).apply(to: records)
        #expect(result.map(\.id) == ["b", "c"])
    }

    @Test("mismo startedAt: desempata por id de forma determinista")
    func tieBreakByID() {
        let records = [record("c", at: 5), record("a", at: 5), record("b", at: 5)]
        #expect(BuildQuery(limit: 10).apply(to: records).map(\.id) == ["a", "b", "c"])
        #expect(
            BuildQuery(limit: 10).apply(to: records.reversed()).map(\.id) == ["a", "b", "c"])
    }

    @Test("límite mayor que el número de registros")
    func limitLargerThanCount() {
        let result = BuildQuery(limit: 50).apply(to: [record("a", at: 1)])
        #expect(result.map(\.id) == ["a"])
    }

    @Test("filtra por proyecto y scheme sin distinguir mayúsculas")
    func filters() {
        let records = [
            record("a", project: "App", scheme: "Debug", at: 1),
            record("b", project: "App", scheme: "Release", at: 2),
            record("c", project: "Other", scheme: "Debug", at: 3),
        ]
        #expect(
            BuildQuery(project: "app", limit: 10).apply(to: records).map(\.id) == ["b", "a"])
        #expect(
            BuildQuery(scheme: "DEBUG", limit: 10).apply(to: records).map(\.id) == ["c", "a"])
        #expect(
            BuildQuery(project: "App", scheme: "Debug", limit: 10).apply(to: records).map(\.id)
                == ["a"])
    }

    @Test("sin filtros ni límite devuelve todos, más nuevos primero")
    func noFiltersNoLimit() {
        let records = [record("a", at: 1), record("b", at: 3), record("c", at: 2)]
        #expect(BuildQuery().apply(to: records).map(\.id) == ["b", "c", "a"])
    }

    @Test("sin coincidencias devuelve vacío")
    func noMatch() {
        #expect(BuildQuery(project: "Nope", limit: 10).apply(to: [record("a", at: 1)]).isEmpty)
    }
}

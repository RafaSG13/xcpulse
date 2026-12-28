import Foundation
import PulseModel
import Testing

@testable import PulseAnalysis

struct SizeDiffTests {
    private func snapshot(
        _ sizes: [String: Int64] = [:], id: String = UUID().uuidString, at time: Double = 0,
        app: String = "com.example.demo", source: SizeSource = .manual,
        configuration: String? = nil
    ) -> SizeSnapshot {
        SizeSnapshot(
            id: UUID(uuidString: id)!, recordedAt: Date(timeIntervalSince1970: time),
            bundleID: app, version: "1", buildNumber: "1", source: source,
            configuration: configuration,
            label: nil, buildID: nil,
            components: sizes.map { SizeComponent(name: $0.key, kind: .framework, bytes: $0.value) }
        )
    }

    private func delta(_ name: String, _ base: Int64?, _ head: Int64?) -> ComponentDelta {
        ComponentDelta(name: name, kind: .framework, base: base, head: head)
    }

    @Test func omitsUnchangedComponents() {
        let diff = diffSizes(
            base: snapshot(["A": 100, "B": 50]), head: snapshot(["A": 150, "B": 50]))

        #expect(diff.rows == [delta("A", 100, 150)])
        #expect(diff.rows.first?.delta == 50)
        #expect(diff.totalDelta == 50)
    }

    @Test func reportsAddedAndRemovedComponentsLargestChangeFirst() {
        let diff = diffSizes(base: snapshot(["D": 20]), head: snapshot(["C": 30]))

        #expect(diff.rows == [delta("C", nil, 30), delta("D", 20, nil)])
        #expect(diff.rows.map(\.delta) == [30, -20])
    }

    @Test func breaksTiesByName() {
        let diff = diffSizes(
            base: snapshot(["Y": 20, "X": 5]), head: snapshot(["Y": 10, "X": 15]))

        #expect(diff.rows.map(\.name) == ["X", "Y"])
    }

    @Test func findsSnapshotByUniquePrefixIgnoringCase() {
        let first = snapshot(id: "AB120000-0000-0000-0000-000000000000")
        let second = snapshot(id: "CD340000-0000-0000-0000-000000000000")

        #expect(findSnapshot(prefix: "ab", in: [first, second]) == .success(first))
        #expect(findSnapshot(prefix: "zz", in: [first, second]) == .failure(.notFound("zz")))
    }

    @Test func rejectsAmbiguousPrefix() {
        let snapshots = [
            snapshot(id: "AB000000-0000-0000-0000-000000000000"),
            snapshot(id: "AC000000-0000-0000-0000-000000000000"),
        ]

        #expect(findSnapshot(prefix: "a", in: snapshots) == .failure(.ambiguous("a")))
    }

    @Test func picksTheTwoNewestOfTheNewestAppAndSource() throws {
        let older = snapshot(at: 1)
        let newer = snapshot(at: 3)
        let snapshots = [
            snapshot(at: 0), newer, snapshot(at: 2, source: .build),
            snapshot(at: 2.5, app: "com.example.other"), older,
        ]

        let pair = try latestPair(in: snapshots)

        #expect(pair.base == older)
        #expect(pair.head == newer)
    }

    @Test func filtersDecideWhichAppAndSourceArePicked() throws {
        let older = snapshot(at: 1, app: "com.example.other", source: .build)
        let newer = snapshot(at: 2, app: "com.example.other", source: .build)
        let snapshots = [older, newer, snapshot(at: 3), snapshot(at: 4)]

        let byApp = try latestPair(in: snapshots, bundleID: "com.example.other")
        let bySource = try latestPair(in: snapshots, source: .build)

        #expect(byApp.head == newer && byApp.base == older)
        #expect(bySource.head == newer && bySource.base == older)
    }

    @Test func pairsOnlySnapshotsOfTheNewestConfiguration() throws {
        let debug = "Debug-iphonesimulator"
        let older = snapshot(at: 1, source: .build, configuration: debug)
        let release = snapshot(at: 2, source: .build, configuration: "Release-iphonesimulator")
        let newer = snapshot(at: 3, source: .build, configuration: debug)

        let pair = try latestPair(in: [older, release, newer])

        #expect(pair.base == older && pair.head == newer)
        #expect(
            throws: SnapshotPairError.needTwo(
                source: .build, bundleID: "com.example.demo", configuration: debug)
        ) {
            try latestPair(in: [release, newer])
        }
    }

    @Test func needsTwoSnapshotsOfTheSameAppAndSource() {
        let snapshots = [snapshot(at: 1, source: .build), snapshot(at: 2)]

        #expect(
            throws: SnapshotPairError.needTwo(source: .manual, bundleID: "com.example.demo")
        ) {
            try latestPair(in: snapshots)
        }
        #expect(throws: SnapshotPairError.noMatch) {
            try latestPair(in: [])
        }
    }
}

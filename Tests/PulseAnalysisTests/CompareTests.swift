import Foundation
import PulseModel
import Testing

@testable import PulseAnalysis

@Suite("Compare")
struct CompareTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 86400

    private func makeBuild(
        scheme: String = "App", start: Date, duration: TimeInterval,
        status: BuildStatus = .succeeded, action: BuildAction = .build
    ) -> BuildRecord {
        BuildRecord(
            id: UUID().uuidString, project: "Proj", derivedDataFolder: "Proj-x", scheme: scheme,
            action: action, startedAt: start, endedAt: start.addingTimeInterval(duration),
            status: status, errors: 0, warnings: 0)
    }

    private func base(_ count: Int, _ duration: TimeInterval, scheme: String = "App")
        -> [BuildRecord]
    {
        (0..<count).map {
            makeBuild(
                scheme: scheme, start: now.addingTimeInterval(-10 * day + Double($0)),
                duration: duration)
        }
    }

    private func head(_ count: Int, _ duration: TimeInterval, scheme: String = "App")
        -> [BuildRecord]
    {
        (0..<count).map {
            makeBuild(
                scheme: scheme, start: now.addingTimeInterval(-3 * day + Double($0)),
                duration: duration)
        }
    }

    private func compare(_ builds: [BuildRecord]) -> [SchemeComparison] {
        compareWindows(builds, now: now, days: 7, thresholdPercent: 10)
    }

    @Test func regression() throws {
        let result = try #require(compare(base(5, 60) + head(5, 72)).first)
        #expect(abs(try #require(result.deltaPercent) - 20) < 0.01)
        #expect(result.verdict == .regression)
    }

    @Test func improvement() throws {
        let result = try #require(compare(base(5, 60) + head(5, 50)).first)
        #expect(abs(try #require(result.deltaPercent) + 16.67) < 0.01)
        #expect(result.verdict == .improvement)
    }

    @Test func exactlyAtThresholdIsNoise() throws {
        let result = try #require(compare(base(5, 100) + head(5, 110)).first)
        #expect(abs(try #require(result.deltaPercent) - 10) < 0.01)
        #expect(result.verdict == .noise)
    }

    @Test func fewSamples() throws {
        let result = try #require(compare(base(5, 60) + head(4, 72)).first)
        #expect(abs(try #require(result.deltaPercent) - 20) < 0.01)
        #expect(result.verdict == .insufficientData)
    }

    @Test func onlyBase() throws {
        let result = try #require(compare(base(5, 60)).first)
        #expect(result.head == nil)
        #expect(result.deltaPercent == nil)
        #expect(result.verdict == .insufficientData)
    }

    @Test func ignoresFailedAndNonBuilds() throws {
        let ignored =
            (0..<3).map {
                makeBuild(
                    start: now.addingTimeInterval(-day + Double($0)), duration: 600,
                    status: .failed)
            }
            + (0..<2).map {
                makeBuild(
                    start: now.addingTimeInterval(-day + Double($0)), duration: 600,
                    action: .clean)
            }
        let result = try #require(compare(base(5, 60) + head(5, 60) + ignored).first)
        #expect(abs(try #require(result.deltaPercent)) < 0.01)
        #expect(result.verdict == .noise)
        #expect(result.head?.count == 5)
    }

    @Test func windowBoundaries() throws {
        let boundary = makeBuild(start: now.addingTimeInterval(-7 * day), duration: 60)
        let atNow = makeBuild(start: now, duration: 60)
        let result = try #require(compare([boundary, atNow]).first)
        #expect(result.head?.count == 1)
        #expect(result.base == nil)
    }

    /// `(action, scheme)` in the order they happened; returns the positions marked clean.
    private func cleanPositions(_ steps: [(BuildAction, String)]) -> [Int] {
        let builds = steps.enumerated().map { index, step in
            makeBuild(
                scheme: step.1, start: now.addingTimeInterval(Double(index)), duration: 1,
                action: step.0)
        }
        // Reversed, since the history is not necessarily in order.
        let ids = cleanBuildIDs(builds.reversed())
        return builds.indices.filter { ids.contains(builds[$0].id) }
    }

    @Test func onlyTheFirstBuildAfterACleanIsClean() {
        #expect(cleanPositions([(.clean, "A"), (.build, "A")]) == [1])
        #expect(cleanPositions([(.clean, "A"), (.build, "A"), (.build, "A")]) == [1])
        #expect(cleanPositions([(.clean, "A"), (.build, "B")]) == [])
        #expect(cleanPositions([(.clean, "A"), (.build, "B"), (.build, "A")]) == [2])
        #expect(cleanPositions([(.build, "A"), (.clean, "A")]) == [])
    }

    @Test func cleanBuildsDoNotCount() throws {
        let clean = makeBuild(start: now.addingTimeInterval(-2 * day), duration: 1, action: .clean)
        let full = makeBuild(start: now.addingTimeInterval(-2 * day + 1), duration: 600)
        let result = try #require(compare(base(5, 60) + head(5, 60) + [clean, full]).first)
        #expect(result.head?.count == 5)
        #expect(result.verdict == .noise)
    }

    @Test(arguments: [(5, 3, 2), (4, 1, 5), (5, 5, 0), (9, 9, 0), (0, 0, 10)])
    func countsMissingBuilds(inBase: Int, inHead: Int, missing: Int) {
        // The failed build keeps the scheme known when both windows are empty.
        let failed = makeBuild(start: now.addingTimeInterval(-day), duration: 1, status: .failed)
        let builds = base(inBase, 60) + head(inHead, 60) + [failed]

        #expect(
            latestShortfall(builds, comparisons: compare(builds))
                == Shortfall(scheme: "App", missing: missing))
    }

    @Test func shortfallIsOfTheLatestBuiltScheme() {
        let builds = head(3, 60, scheme: "New") + base(5, 60, scheme: "Old")

        #expect(
            latestShortfall(builds, comparisons: compare(builds))
                == Shortfall(scheme: "New", missing: 7))
        #expect(latestShortfall([], comparisons: []) == nil)
    }

    @Test func sortOrder() {
        let builds =
            base(5, 60, scheme: "Noise") + head(5, 60, scheme: "Noise")
            + base(1, 60, scheme: "Lonely")
            + base(5, 60, scheme: "Slow") + head(5, 90, scheme: "Slow")
        let result = compare(builds)
        #expect(result.map(\.scheme) == ["Slow", "Noise", "Lonely"])
        #expect(result.map(\.verdict) == [.regression, .noise, .insufficientData])
    }
}

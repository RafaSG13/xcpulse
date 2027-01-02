import Foundation
import PulseModel
import Testing

@testable import PulseAnalysis

private func build(_ id: String, project: String) -> BuildRecord {
    let start = Date(timeIntervalSince1970: 0)
    return BuildRecord(
        id: id, project: project, derivedDataFolder: "\(project)-abc", scheme: project,
        action: .build, startedAt: start, endedAt: start.addingTimeInterval(10),
        status: .succeeded, errors: 0, warnings: 0)
}

private func snapshot(buildID: String?) -> SizeSnapshot {
    SizeSnapshot(
        recordedAt: Date(timeIntervalSince1970: 0), bundleID: "com.example.app", version: "1",
        buildNumber: "1", source: buildID == nil ? .manual : .build, configuration: nil,
        label: nil, buildID: buildID, components: [])
}

@Test func listsEachProjectOnceSortedIgnoringCase() {
    let builds = [
        build("1", project: "nimbus"), build("2", project: "Atlas"),
        build("3", project: "Nimbus"),
    ]

    #expect(projectNames(builds) == ["Atlas", "Nimbus"])
    #expect(projectNames(builds.reversed()) == ["Atlas", "Nimbus"])
    #expect(projectNames([]) == [])
}

@Test(arguments: [
    (nil, nil),
    ("nimbus", "Nimbus"),
    ("Old", nil),
    ("", nil),
] as [(String?, String?)])
func resolvesSavedProject(saved: String?, expected: String?) {
    #expect(resolveProject(saved, in: ["Atlas", "Nimbus"]) == expected)
}

@Test func keepsOnlySizesOfTheGivenBuilds() {
    let mine = snapshot(buildID: "1")
    let all = [mine, snapshot(buildID: "2"), snapshot(buildID: nil)]

    #expect(snapshots(all, of: [build("1", project: "Nimbus")]) == [mine])
    #expect(snapshots(all, of: []) == [])
}

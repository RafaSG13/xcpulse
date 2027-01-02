//
//  ProjectFilter.swift
//  xcpulse
//

import Foundation
import PulseModel

/// Names of the projects with recorded builds, sorted, one per name ignoring case.
public func projectNames(_ builds: [BuildRecord]) -> [String] {
    var names: [String: String] = [:]
    for build in builds {
        let key = build.project.lowercased()
        // The smallest spelling wins, so the result does not depend on the order of `builds`.
        names[key] = names[key].map { min($0, build.project) } ?? build.project
    }
    return names.values.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
}

/// The entry of `projects` equal to `name` ignoring case; `nil`, meaning all projects,
/// if `name` is `nil` or is no longer there.
public func resolveProject(_ name: String?, in projects: [String]) -> String? {
    guard let name else { return nil }
    return projects.first { $0.caseInsensitiveCompare(name) == .orderedSame }
}

/// The snapshots measured after one of `builds`. Sizes recorded by hand belong to no build.
public func snapshots(
    _ snapshots: [SizeSnapshot], of builds: [BuildRecord]
) -> [SizeSnapshot] {
    let ids = Set(builds.map(\.id))
    return snapshots.filter { snapshot in snapshot.buildID.map(ids.contains) ?? false }
}

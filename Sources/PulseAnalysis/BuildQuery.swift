import Foundation
import PulseModel

/// Filters and limits recorded builds, newest first.
public struct BuildQuery: Sendable, Equatable {
    /// Project name to keep, compared case-insensitively. `nil` keeps all projects.
    public var project: String?
    /// Scheme name to keep, compared case-insensitively. `nil` keeps all schemes.
    public var scheme: String?
    /// Maximum number of records returned. `nil` means no limit.
    public var limit: Int?

    /// Creates a query.
    public init(project: String? = nil, scheme: String? = nil, limit: Int? = nil) {
        self.project = project
        self.scheme = scheme
        self.limit = limit
    }

    /// Case-insensitive equality filters, then sort by `startedAt` descending (ties broken by `id` ascending), then `prefix(limit)`.
    public func apply(to builds: [BuildRecord]) -> [BuildRecord] {
        let sorted =
            builds
            .filter { matches($0.project, project) && matches($0.scheme, scheme) }
            .sorted { $0.startedAt != $1.startedAt ? $0.startedAt > $1.startedAt : $0.id < $1.id }
        guard let limit else { return sorted }
        return Array(sorted.prefix(max(limit, 0)))
    }

    private func matches(_ value: String, _ filter: String?) -> Bool {
        guard let filter else { return true }
        return value.caseInsensitiveCompare(filter) == .orderedSame
    }
}

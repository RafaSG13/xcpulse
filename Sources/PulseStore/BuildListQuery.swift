import Foundation
import PulseModel

/// Filters and limits recorded builds for listing, newest first.
public struct BuildListQuery: Sendable, Equatable {
    /// Maximum number of records returned.
    public let limit: Int
    /// Exact project name to keep, compared case-insensitively.
    public let project: String?
    /// Exact scheme name to keep, compared case-insensitively.
    public let scheme: String?

    /// Creates a query.
    public init(limit: Int, project: String? = nil, scheme: String? = nil) {
        self.limit = limit
        self.project = project
        self.scheme = scheme
    }

    /// Returns matching records sorted by `startedAt` descending, at most `limit`.
    public func apply(to records: [BuildRecord]) -> [BuildRecord] {
        let filtered = records.filter {
            Self.matches($0.project, project) && Self.matches($0.scheme, scheme)
        }
        return Array(filtered.sorted { $0.startedAt > $1.startedAt }.prefix(max(limit, 0)))
    }

    private static func matches(_ value: String, _ filter: String?) -> Bool {
        guard let filter else { return true }
        return value.caseInsensitiveCompare(filter) == .orderedSame
    }
}

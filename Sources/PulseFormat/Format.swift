//
//  Format.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

import Foundation
import PulseModel

/// Rounds to whole seconds (schoolbook rounding); negatives → 0.
/// <60 → "45s"; <3600 → "1m 05s"; else "1h 02m".
public func formatDuration(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds.rounded()))

    if total < 60 {
        return "\(total)s"
    }
    if total < 3600 {
        return "\(total / 60)m \(twoDigits(total % 60))s"
    }
    return "\(total / 3600)h \(twoDigits(total % 3600 / 60))m"
}

/// <60 s → "45s"; <3600 → "23m" (seconds dropped); else "1h 05m".
public func formatDurationShort(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds.rounded()))

    if total >= 60 && total < 3600 {
        return "\(total / 60)m"
    }
    return formatDuration(seconds)
}

/// Time of day as "HH:mm".
public func formatTime(_ date: Date, timeZone: TimeZone = .current) -> String {
    dateFormatter("HH:mm", timeZone: timeZone).string(from: date)
}

/// `String(format: "%+.1f%%", value)`: "+29.0%", "-3.4%", "+0.0%".
public func formatPercent(_ value: Double) -> String {
    String(format: "%+.1f%%", value)
}

/// Decimal units: |b| < 1000 → "999 B"; < 1e6 → "1.0 KB"; < 1e9 → "1.2 MB"; else "2.50 GB".
public func formatBytes(_ bytes: Int64) -> String {
    let magnitude = bytes.magnitude
    if magnitude < 1000 {
        return "\(bytes) B"
    }
    if magnitude < 1_000_000 {
        return String(format: "%.1f KB", Double(bytes) / 1e3)
    }
    if magnitude < 1_000_000_000 {
        return String(format: "%.1f MB", Double(bytes) / 1e6)
    }
    return String(format: "%.2f GB", Double(bytes) / 1e9)
}

/// "+" / "-" followed by `formatBytes` of the absolute value; 0 → "0 B".
public func formatByteDelta(_ bytes: Int64) -> String {
    guard bytes != 0 else { return formatBytes(0) }
    return (bytes > 0 ? "+" : "-") + formatBytes(abs(bytes))
}

/// First 8 characters of a snapshot id, lowercased.
public func shortID(_ id: UUID) -> String {
    id.uuidString.prefix(8).lowercased()
}

public func renderTable(headers: [String], rows: [[String]]) -> String {
    guard !headers.isEmpty else { return "" }

    var widths = headers.map(\.count)
    for row in rows {
        for (index, cell) in row.enumerated() where index < widths.count {
            widths[index] = max(widths[index], cell.count)
        }
    }

    let lines = [headers] + rows
    return lines.map { formatLine($0, widths) }.joined(separator: "\n")
}

public func buildsTable(_ records: [BuildRecord], timeZone: TimeZone = .current) -> String {
    let headers = [
        "DATE", "PROJECT", "SCHEME", "ACTION", "DURATION", "STATUS", "ERRORS", "WARNINGS",
    ]

    let formatter = dateFormatter("yyyy-MM-dd HH:mm", timeZone: timeZone)

    let rows = records.map { record in
        [
            formatter.string(from: record.startedAt),
            record.project,
            record.scheme,
            record.action.rawValue,
            formatDuration(record.duration),
            record.status.rawValue,
            String(record.errors),
            String(record.warnings),
        ]
    }

    return renderTable(headers: headers, rows: rows)
}

/// Table of size measurements, in the order given.
public func sizesTable(_ snapshots: [SizeSnapshot], timeZone: TimeZone = .current) -> String {
    let headers = ["ID", "DATE", "APP", "VERSION", "SOURCE", "CONFIG", "LABEL", "TOTAL"]
    let formatter = dateFormatter("yyyy-MM-dd HH:mm", timeZone: timeZone)

    let rows = snapshots.map { snapshot in
        [
            shortID(snapshot.id),
            formatter.string(from: snapshot.recordedAt),
            snapshot.bundleID,
            snapshot.version,
            snapshot.source.rawValue,
            snapshot.configuration ?? "-",
            snapshot.label ?? "-",
            formatBytes(snapshot.totalBytes),
        ]
    }

    return renderTable(headers: headers, rows: rows)
}

private func dateFormatter(_ format: String, timeZone: TimeZone) -> DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = timeZone
    formatter.dateFormat = format
    return formatter
}

private func twoDigits(_ value: Int) -> String {
    value < 10 ? "0\(value)" : "\(value)"
}

private func formatLine(_ row: [String], _ widths: [Int]) -> String {
    var line = row.enumerated().map { index, cell in
        let width = index < widths.count ? widths[index] : cell.count
        return cell.padding(toLength: width, withPad: " ", startingAt: 0)
    }.joined(separator: "  ")

    while line.last == " " { line.removeLast() }
    return line
}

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

/// `String(format: "%+.1f%%", value)`: "+29.0%", "-3.4%", "+0.0%".
public func formatPercent(_ value: Double) -> String {
    String(format: "%+.1f%%", value)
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

    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = timeZone
    formatter.dateFormat = "yyyy-MM-dd HH:mm"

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

import Foundation
import PulseModel
import Testing

@testable import PulseAnalysis

@Suite("Daily")
struct DailyTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(day: Int, _ hour: Int = 12, _ minute: Int = 0, _ second: Int = 0) -> Date {
        calendar.date(
            from: DateComponents(
                year: 2026, month: 3, day: day, hour: hour, minute: minute, second: second))!
    }

    private func record(
        _ id: String, action: BuildAction = .build, start: Date, seconds: Double
    ) -> BuildRecord {
        BuildRecord(
            id: id, project: "Demo", derivedDataFolder: "Demo-abc", scheme: "Demo",
            action: action, startedAt: start, endedAt: start.addingTimeInterval(seconds),
            status: .succeeded, errors: 0, warnings: 0)
    }

    private var builds: [BuildRecord] {
        [
            record("a", start: date(day: 10, 9), seconds: 60),
            record("b", start: date(day: 10, 15), seconds: 120),
            record("c", start: date(day: 11, 10), seconds: 30),
            record("d", action: .clean, start: date(day: 11, 11), seconds: 500),
        ]
    }

    @Test("agrupa por día, ignora clean y ordena ascendente")
    func twoDays() {
        let totals = dailyTotals(builds.reversed(), calendar: calendar)
        #expect(totals.count == 2)
        #expect(totals[0].day == date(day: 10, 0))
        #expect(totals[0].summary.count == 2)
        #expect(totals[0].summary.total == 180)
        #expect(totals[1].day == date(day: 11, 0))
        #expect(totals[1].summary.count == 1)
    }

    @Test("hoy cuenta solo los builds del día de now")
    func today() {
        let summary = todaySummary(builds, now: date(day: 11, 18), calendar: calendar)
        #expect(summary?.count == 1)
        #expect(summary?.total == 30)
    }

    @Test("hoy vacío devuelve nil")
    func todayEmpty() {
        #expect(todaySummary(builds, now: date(day: 12), calendar: calendar) == nil)
    }

    @Test("un build a las 23:59:59 no cuenta al día siguiente")
    func midnight() {
        let late = [record("x", start: date(day: 10, 23, 59, 59), seconds: 5)]
        #expect(todaySummary(late, now: date(day: 11, 0, 0, 1), calendar: calendar) == nil)
    }

    @Test("los últimos días incluyen los huecos y dejan fuera lo anterior")
    func lastDaysWithGaps() {
        let slots = lastDays(builds, days: 3, now: date(day: 12, 18), calendar: calendar)
        #expect(slots.map(\.day) == [date(day: 10, 0), date(day: 11, 0), date(day: 12, 0)])
        #expect(slots.map(\.summary?.total) == [180, 30, nil])
        #expect(
            lastDays(builds, days: 2, now: date(day: 12), calendar: calendar).map(\.summary?.total)
                == [30, nil])
    }

    @Test("solo clean hoy devuelve nil")
    func onlyClean() {
        let cleans = [record("x", action: .clean, start: date(day: 11), seconds: 5)]
        #expect(todaySummary(cleans, now: date(day: 11), calendar: calendar) == nil)
        #expect(dailyTotals(cleans, calendar: calendar).isEmpty)
    }
}

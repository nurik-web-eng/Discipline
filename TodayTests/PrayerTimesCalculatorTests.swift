import XCTest
@testable import Today

final class PrayerTimesCalculatorTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Yekaterinburg")!
        return calendar
    }()

    /// Эталон для Уфы: сверен с независимым источником (метод MWL, ханафитский Аср).
    /// Минуты от местной полуночи.
    private struct Reference {
        let year: Int
        let month: Int
        let day: Int
        let minutes: [Prayer: Int]
        let rule: HighLatitudeRule?
    }

    private let references: [Reference] = [
        Reference(year: 2026, month: 12, day: 4,
                  minutes: [.fajr: 426, .sunrise: 560, .dhuhr: 786,
                            .asr: 904, .maghrib: 1013, .isha: 1139],
                  rule: nil),
        Reference(year: 2026, month: 3, day: 20,
                  minutes: [.fajr: 316, .sunrise: 439, .dhuhr: 804,
                            .asr: 1046, .maghrib: 1168, .isha: 1284],
                  rule: nil),
        Reference(year: 2026, month: 9, day: 15,
                  minutes: [.fajr: 280, .sunrise: 408, .dhuhr: 791,
                            .asr: 1049, .maghrib: 1175, .isha: 1294],
                  rule: nil),
        Reference(year: 2026, month: 1, day: 15,
                  minutes: [.fajr: 439, .sunrise: 571, .dhuhr: 805,
                            .asr: 931, .maghrib: 1040, .isha: 1164],
                  rule: nil),
        Reference(year: 2026, month: 6, day: 21,
                  minutes: [.fajr: 158, .sunrise: 279, .dhuhr: 798,
                            .asr: 1143, .maghrib: 1317, .isha: 1431],
                  rule: .angleBased),
        Reference(year: 2026, month: 5, day: 10,
                  minutes: [.fajr: 171, .sunrise: 319, .dhuhr: 793,
                            .asr: 1113, .maghrib: 1266, .isha: 1466],
                  rule: .angleBased)
    ]

    func testUfaMatchesReference() {
        let settings = PrayerSettings()
        let calculator = PrayerTimesCalculator(settings: settings)

        for reference in references {
            let start = calendar.date(from: DateComponents(year: reference.year,
                                                           month: reference.month,
                                                           day: reference.day))!
            let day = calculator.day(containing: start, calendar: calendar)
            let base = calendar.startOfDay(for: start)

            for (prayer, expected) in reference.minutes {
                guard let actualDate = day.time(for: prayer) else {
                    XCTFail("Нет времени \(prayer.rawValue) на \(reference.year)-\(reference.month)-\(reference.day)")
                    continue
                }
                let actual = Int((actualDate.timeIntervalSince(base) / 60).rounded())
                XCTAssertLessThanOrEqual(
                    abs(actual - expected), 2,
                    "\(prayer.rawValue) на \(reference.year)-\(reference.month)-\(reference.day): ожидали \(expected), получили \(actual)"
                )
            }

            XCTAssertEqual(day.appliedRule, reference.rule,
                           "Правило белых ночей для \(reference.year)-\(reference.month)-\(reference.day)")
        }
    }

    func testOffsetShiftsPrayer() {
        var settings = PrayerSettings()
        settings.setOffset(5, for: .dhuhr)

        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4))!
        let day = PrayerTimesCalculator(settings: settings).day(containing: start, calendar: calendar)
        let base = calendar.startOfDay(for: start)

        guard let dhuhr = day.time(for: .dhuhr) else {
            return XCTFail("Зухр не рассчитан")
        }
        XCTAssertEqual(Int((dhuhr.timeIntervalSince(base) / 60).rounded()), 791)
    }

    func testPrayerTimesSkipSunrise() {
        let day = PrayerTimesCalculator(settings: PrayerSettings()).day(containing: Date(), calendar: calendar)
        let list = day.prayerTimes()

        XCTAssertEqual(list.count, 5)
        XCTAssertFalse(list.contains { $0.prayer == .sunrise })
        XCTAssertEqual(list.first?.prayer, .fajr)
        XCTAssertEqual(list.last?.prayer, .isha)
    }
}

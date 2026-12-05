import XCTest
@testable import Today

final class SleepTests: XCTestCase {

    func testDurationAcrossMidnight() {
        var settings = SleepSettings()
        settings.bedtimeHour = 23
        settings.bedtimeMinute = 0
        settings.wakeHour = 5
        settings.wakeMinute = 0

        XCTAssertEqual(settings.durationMinutes, 360)
        XCTAssertEqual(settings.durationLabel, "6 ч 0 мин")
        XCTAssertEqual(settings.bedtimeLabel, "23:00")
        XCTAssertEqual(settings.wakeLabel, "05:00")
    }

    func testDurationWhenWakeIsSameDay() {
        var settings = SleepSettings()
        settings.bedtimeHour = 1
        settings.bedtimeMinute = 0
        settings.wakeHour = 9
        settings.wakeMinute = 30

        XCTAssertEqual(settings.durationMinutes, 510)
        XCTAssertEqual(settings.durationLabel, "8 ч 30 мин")
    }

    func testCardsStayInPoolAndStableWithinDay() {
        let date = Date()
        let morning = DailyCardLibrary.card(for: .morning, date: date)
        let night = DailyCardLibrary.card(for: .night, date: date)

        XCTAssertTrue(DailyCardLibrary.morning.contains { $0.id == morning.id })
        XCTAssertTrue(DailyCardLibrary.night.contains { $0.id == night.id })
        XCTAssertEqual(DailyCardLibrary.card(for: .morning, date: date).id, morning.id)
    }

    func testSettingsRoundTrip() throws {
        var settings = SleepSettings()
        settings.reminderMinutesBefore = 45
        settings.morningCardEnabled = false
        settings.bedtimeHour = 22
        settings.bedtimeMinute = 30

        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(SleepSettings.self, from: data)

        XCTAssertEqual(decoded, settings)
    }
}

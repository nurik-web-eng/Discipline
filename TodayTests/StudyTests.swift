import XCTest
@testable import Today

final class GradeCalculatorTests: XCTestCase {

    func testWeightedAverageFromSpec() {
        // Оценки 5 (вес 2), 4 (вес 1), 5 (вес 2) → 4.8
        let subjectID = UUID()
        let grades = [
            Grade(subjectID: subjectID, value: 5, workType: "контрольная", weight: 2),
            Grade(subjectID: subjectID, value: 4, workType: "домашняя", weight: 1),
            Grade(subjectID: subjectID, value: 5, workType: "контрольная", weight: 2)
        ]

        XCTAssertEqual(GradeCalculator.weightedAverage(grades), 4.8, accuracy: 0.001)
        // Округление в пользу ученика: 4.8 → 5
        XCTAssertEqual(GradeCalculator.termGrade(grades), 5)
    }

    func testRoundingHalfGoesUp() {
        let subjectID = UUID()
        let grades = [
            Grade(subjectID: subjectID, value: 4, weight: 1),
            Grade(subjectID: subjectID, value: 5, weight: 1)
        ]

        XCTAssertEqual(GradeCalculator.weightedAverage(grades), 4.5, accuracy: 0.001)
        XCTAssertEqual(GradeCalculator.termGrade(grades), 5)
    }

    func testEmptyGradesGiveZero() {
        XCTAssertEqual(GradeCalculator.weightedAverage([]), 0)
        XCTAssertEqual(GradeCalculator.termGrade([]), 0)
    }
}

final class LearningEngineTests: XCTestCase {

    func testWeekStartIsMonday() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Yekaterinburg")!

        // 4 декабря 2026 — пятница.
        let friday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4))!
        let start = LearningEngine.weekStart(for: friday, calendar: calendar)
        let components = calendar.dateComponents([.year, .month, .day], from: start)

        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 11)
        XCTAssertEqual(components.day, 30)
    }

    func testDigestMentionsHomework() {
        let subject = Subject(name: "Алгебра")
        let homework = [Homework(subjectID: subject.id, text: "№451", isDone: false)]

        let digest = LearningEngine.tomorrowDigest(slots: [],
                                                   homework: homework,
                                                   subjects: [subject])

        XCTAssertTrue(digest.contains("Завтра уроков нет"))
        XCTAssertTrue(digest.contains("не сделано ДЗ: 1"))
    }

    func testDigestWithLessonsAndNoHomework() {
        let subject = Subject(name: "Физика")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Yekaterinburg")!

        let friday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4))!
        let saturday = WeekdayNames.number(for: calendar.date(byAdding: .day, value: 1, to: friday)!, calendar: calendar)

        let slot = ScheduleSlot(weekday: saturday, startMinutes: 540, endMinutes: 585, subjectID: subject.id)
        let digest = LearningEngine.tomorrowDigest(slots: [slot],
                                                   homework: [],
                                                   subjects: [subject],
                                                   date: friday,
                                                   calendar: calendar)

        XCTAssertTrue(digest.contains("Физика"))
        XCTAssertTrue(digest.contains("домашка сделана"))
    }
}

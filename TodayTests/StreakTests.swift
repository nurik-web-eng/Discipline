import XCTest
@testable import Today

final class StreakTests: XCTestCase {

    func testCurrentStreakCountsBackFromToday() {
        XCTAssertEqual(StreakCalculator.currentStreak([.done, .done, .done]), 3)
        XCTAssertEqual(StreakCalculator.currentStreak([.done, .done, .missed]), 0)
        XCTAssertEqual(StreakCalculator.currentStreak([.missed, .missed, .done]), 1)
    }

    func testExplicitSkipDoesNotBreak() {
        XCTAssertEqual(StreakCalculator.currentStreak([.done, .skipped, .done]), 3)
        XCTAssertEqual(StreakCalculator.currentStreak([.done, .partial, .done]), 1)
    }

    func testNotConfiguredIsSkipped() {
        XCTAssertEqual(StreakCalculator.currentStreak([.done, .notConfigured, .done]), 2)
    }

    func testLongestStreak() {
        XCTAssertEqual(StreakCalculator.longestStreak([.missed, .done, .done, .missed, .done]), 2)
        XCTAssertEqual(StreakCalculator.longestStreak([.done, .done, .done]), 3)
        XCTAssertEqual(StreakCalculator.longestStreak([]), 0)
    }
}

final class DayAggregatorTests: XCTestCase {

    func testMeals() {
        var inputs = DayInputs()

        inputs.loggedMeals = [.breakfast, .lunch, .dinner]
        XCTAssertEqual(DayAggregator.status(for: .eat, inputs: inputs), .done)

        inputs.loggedMeals = [.breakfast, .lunch]
        XCTAssertEqual(DayAggregator.status(for: .eat, inputs: inputs), .partial)

        inputs.loggedMeals = []
        XCTAssertEqual(DayAggregator.status(for: .eat, inputs: inputs), .notConfigured)
    }

    func testPrayers() {
        var inputs = DayInputs()

        inputs.prayerStatuses = [.done, .done, .done, .done, .done]
        XCTAssertEqual(DayAggregator.status(for: .pray, inputs: inputs), .done)

        inputs.prayerStatuses = [.done, .done, .notMarked, .notMarked, .notMarked]
        XCTAssertEqual(DayAggregator.status(for: .pray, inputs: inputs), .partial)

        inputs.prayerStatuses = [.notMarked, .notMarked, .notMarked, .notMarked, .notMarked]
        XCTAssertEqual(DayAggregator.status(for: .pray, inputs: inputs), .missed)

        inputs.prayerStatuses = []
        XCTAssertEqual(DayAggregator.status(for: .pray, inputs: inputs), .notConfigured)
    }

    func testTrainingAndSleep() {
        var inputs = DayInputs()
        XCTAssertEqual(DayAggregator.status(for: .train, inputs: inputs), .missed)

        inputs.hasWorkout = true
        XCTAssertEqual(DayAggregator.status(for: .train, inputs: inputs), .done)

        inputs.hasSleepLog = true
        XCTAssertEqual(DayAggregator.status(for: .sleep, inputs: inputs), .done)
    }

    func testStudy() {
        var inputs = DayInputs()
        inputs.hasStudyActivity = true
        inputs.pendingHomework = 2
        XCTAssertEqual(DayAggregator.status(for: .study, inputs: inputs), .partial)

        inputs.pendingHomework = 0
        XCTAssertEqual(DayAggregator.status(for: .study, inputs: inputs), .done)

        inputs.hasStudyActivity = false
        XCTAssertEqual(DayAggregator.status(for: .study, inputs: inputs), .notConfigured)
    }
}

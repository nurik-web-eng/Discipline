import XCTest
@testable import Today

final class TrainDomainTests: XCTestCase {

    func testVolleyballCaloriesMatchSpec() {
        // Из спеки: волейбол 70 кг, 90 мин, MET 4.0 → ≈420 ккал.
        let calories = CaloriesFromWorkout.estimate(kind: .activity,
                                                    activity: .volleyball,
                                                    weightKg: 70,
                                                    durationMinutes: 90)
        XCTAssertEqual(calories, 420, accuracy: 0.5)
    }

    func testHealthKitValueWinsOverEstimate() {
        let calories = CaloriesFromWorkout.estimate(kind: .activity,
                                                    activity: .running,
                                                    weightKg: 66,
                                                    durationMinutes: 30,
                                                    healthKitCalories: 512)
        XCTAssertEqual(calories, 512, accuracy: 0.001)
    }

    func testStrengthUsesStrengthMet() {
        // Силовая: MET 5.0
        let calories = CaloriesFromWorkout.estimate(kind: .strength,
                                                    activity: nil,
                                                    weightKg: 66,
                                                    durationMinutes: 60)
        XCTAssertEqual(calories, 330, accuracy: 0.5)
    }

    func testHeatmapIsNormalizedAndIgnoresOldLogs() {
        let now = Date()
        let recent = WorkoutLog(date: now.addingTimeInterval(-3600),
                                kind: .activity,
                                activity: .volleyball,
                                durationMinutes: 60,
                                activeCalories: 300,
                                muscleLoad: [.quadriceps: 0.8, .calves: 0.4])

        let old = WorkoutLog(date: now.addingTimeInterval(-60 * 60 * 24 * 30),
                             kind: .strength,
                             durationMinutes: 60,
                             activeCalories: 200,
                             muscleLoad: [.quadriceps: 5.0])

        let heatmap = MuscleHeatmapBuilder.heatmap(logs: [recent, old], days: 7, now: now)

        XCTAssertEqual(heatmap[.quadriceps] ?? 0, 1.0, accuracy: 0.001)
        XCTAssertEqual(heatmap[.calves] ?? 0, 0.5, accuracy: 0.001)
        XCTAssertNil(heatmap[.chest])
    }

    func testSuggestionPrefersColdMuscles() {
        let chestExercise = Exercise(name: "Жим лёжа", primary: [.chest])
        let legsExercise = Exercise(name: "Приседания", primary: [.quadriceps])
        let backExercise = Exercise(name: "Подтягивания", primary: [.upperBack])

        let heatmap: [MuscleKey: Double] = [.chest: 1.0]
        let cold = WorkoutSuggestionEngine.coldMuscles(heatmap: heatmap)
        XCTAssertFalse(cold.contains(.chest))
        XCTAssertTrue(cold.contains(.quadriceps))

        let suggestions = WorkoutSuggestionEngine.suggest(for: cold,
                                                          exercises: [chestExercise, legsExercise, backExercise])
        XCTAssertFalse(suggestions.contains { $0.name == "Жим лёжа" })
        XCTAssertTrue(suggestions.contains { $0.name == "Приседания" })
    }
}

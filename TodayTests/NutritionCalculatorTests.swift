import XCTest
@testable import Today

final class NutritionCalculatorTests: XCTestCase {

    func testMaleMifflinStJeor() {
        let input = NutritionInput(gender: .male,
                                   age: 26,
                                   weightKg: 66,
                                   heightCm: 174,
                                   activityLevel: .moderate,
                                   goal: .maintain)
        let result = NutritionCalculator.calculate(input)

        // 10×66 + 6.25×174 − 5×26 + 5 = 1622.5
        XCTAssertEqual(result.bmr, 1622.5, accuracy: 0.5)
        XCTAssertEqual(result.tdee, 1622.5 * 1.55, accuracy: 0.5)
        XCTAssertEqual(result.targetCalories, 2510, accuracy: 0.001)
        XCTAssertEqual(result.proteinG, 120, accuracy: 0.001)
        XCTAssertEqual(result.fatG, 60, accuracy: 0.001)
        XCTAssertEqual(result.carbG, 375, accuracy: 0.001)
        XCTAssertEqual(result.formulaVersion, "mifflin-1")
        XCTAssertFalse(result.doubleCountGuardApplied)
    }

    func testRealProfileDefaults() {
        // Реальные параметры владельца: 66 кг, 178 см, 14 лет.
        let input = NutritionInput(gender: .male,
                                   age: 14,
                                   weightKg: 66,
                                   heightCm: 178,
                                   activityLevel: .moderate,
                                   goal: .maintain)
        let result = NutritionCalculator.calculate(input)

        // 10×66 + 6.25×178 − 5×14 + 5 = 1707.5
        XCTAssertEqual(result.bmr, 1707.5, accuracy: 0.5)
        XCTAssertEqual(result.targetCalories, 2650, accuracy: 0.001)
        XCTAssertEqual(result.proteinG, 120, accuracy: 0.001)
        XCTAssertEqual(result.fatG, 60, accuracy: 0.001)
        XCTAssertEqual(result.carbG, 410, accuracy: 0.001)
    }

    func testFemaleLoseStaysAboveBMR() {
        let input = NutritionInput(gender: .female,
                                   age: 22,
                                   weightKg: 80,
                                   heightCm: 165,
                                   activityLevel: .sedentary,
                                   goal: .lose)
        let result = NutritionCalculator.calculate(input)

        // 10×80 + 6.25×165 − 5×22 − 161 = 1560.25
        XCTAssertEqual(result.bmr, 1560.25, accuracy: 0.5)
        // 1560.25 × 1.2 × 0.85 = 1591.455 → округление до 10
        XCTAssertEqual(result.targetCalories, 1590, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(result.targetCalories, result.bmr)
    }

    func testManualOverrideClampedToBMR() {
        let input = NutritionInput(gender: .female,
                                   age: 22,
                                   weightKg: 80,
                                   heightCm: 165,
                                   activityLevel: .sedentary,
                                   goal: .lose,
                                   manualOverrides: ["targetCalories": 1000])
        let result = NutritionCalculator.calculate(input)

        XCTAssertEqual(result.targetCalories, 1560, accuracy: 0.001)
    }

    func testDoubleCountGuardOnHighActivity() {
        let base = NutritionInput(gender: .male,
                                  age: 26,
                                  weightKg: 66,
                                  heightCm: 174,
                                  activityLevel: .high,
                                  goal: .maintain)
        let withWorkout = NutritionInput(gender: .male,
                                         age: 26,
                                         weightKg: 66,
                                         heightCm: 174,
                                         activityLevel: .high,
                                         goal: .maintain,
                                         workoutCaloriesToday: 500)

        let baseResult = NutritionCalculator.calculate(base)
        let workoutResult = NutritionCalculator.calculate(withWorkout)

        XCTAssertTrue(workoutResult.doubleCountGuardApplied)
        XCTAssertEqual(workoutResult.targetCalories, baseResult.targetCalories, accuracy: 0.001)
    }

    func testWorkoutBonusAddedOnModerateActivity() {
        let base = NutritionInput(gender: .male,
                                  age: 26,
                                  weightKg: 66,
                                  heightCm: 174,
                                  activityLevel: .moderate,
                                  goal: .maintain)
        let withWorkout = NutritionInput(gender: .male,
                                         age: 26,
                                         weightKg: 66,
                                         heightCm: 174,
                                         activityLevel: .moderate,
                                         goal: .maintain,
                                         workoutCaloriesToday: 300)

        let baseResult = NutritionCalculator.calculate(base)
        let workoutResult = NutritionCalculator.calculate(withWorkout)

        XCTAssertFalse(workoutResult.doubleCountGuardApplied)
        XCTAssertEqual(workoutResult.targetCalories, baseResult.targetCalories + 300, accuracy: 10)
        XCTAssertGreaterThanOrEqual(workoutResult.proteinG, baseResult.proteinG)
    }
}

final class PortionConverterTests: XCTestCase {

    func testPiecesToGrams() {
        XCTAssertEqual(PortionConverter.grams(fromPieces: 2, gramsPerPiece: 120), 240, accuracy: 0.001)
    }

    func testKilogramsToGrams() {
        XCTAssertEqual(PortionConverter.grams(fromKilograms: 1.5), 1500, accuracy: 0.001)
    }

    func testGramsToPieces() {
        XCTAssertEqual(PortionConverter.pieces(fromGrams: 240, gramsPerPiece: 120) ?? 0, 2, accuracy: 0.001)
        XCTAssertNil(PortionConverter.pieces(fromGrams: 100, gramsPerPiece: 0))
    }

    func testAmountInGrams() {
        XCTAssertEqual(PortionConverter.amountInGrams(amount: 2, unit: .piece, gramsPerPiece: 120) ?? 0, 240, accuracy: 0.001)
        XCTAssertEqual(PortionConverter.amountInGrams(amount: 150, unit: .gram, gramsPerPiece: nil) ?? 0, 150, accuracy: 0.001)
        XCTAssertNil(PortionConverter.amountInGrams(amount: 1, unit: .piece, gramsPerPiece: nil))
    }
}

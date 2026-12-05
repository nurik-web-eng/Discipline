import Foundation

/// Дневная норма: BMR → TDEE → цель → БЖУ.
/// Чистая функция без SwiftData и SwiftUI — так её можно покрыть тестами.
enum NutritionCalculator {

    static let formulaVersion = "mifflin-1"

    /// Распределение калорий по приёмам по умолчанию.
    static let defaultMealDistribution: [MealType: Double] = [
        .breakfast: 0.25,
        .lunch: 0.40,
        .dinner: 0.35
    ]

    static func calculate(_ input: NutritionInput) -> NutritionResult {
        // BMR по Миффлину–Сан Жеору.
        let sexConstant: Double = input.gender == .male ? 5.0 : -161.0
        let rawBMR = 10.0 * input.weightKg + 6.25 * input.heightCm - 5.0 * Double(input.age) + sexConstant
        let bmr = max(0, rawBMR)

        let tdee = bmr * input.activityLevel.coefficient

        // Защита от двойного счёта: при высокой активности добавка не применяется.
        let guardApplied = input.activityLevel.doubleCountsWorkoutCalories
        let workoutBonus = guardApplied ? 0 : max(0, input.workoutCaloriesToday ?? 0)

        var target = tdee * input.goal.factor + workoutBonus
        if let override = input.manualOverrides["targetCalories"] {
            target = override
        }
        // Цель не может быть ниже BMR — иначе это уже не дефицит, а вред.
        target = max(target, bmr)
        target = round(target, to: 10)

        // Белок: 1.6–2.0 г/кг; в день тренировки — ближе к 2.0, силовая добавляет ещё.
        var protein = input.weightKg * (workoutBonus > 0 ? 2.0 : 1.8)
        if input.isStrengthDay {
            protein += 12
        }
        if let override = input.manualOverrides["proteinG"] {
            protein = override
        }
        protein = round(protein, to: 5)

        // Жиры: 0.8–1.0 г/кг.
        var fat = input.weightKg * 0.9
        if let override = input.manualOverrides["fatG"] {
            fat = override
        }
        fat = round(fat, to: 5)

        // Углеводы — остаток калорий.
        var carbs = max(0, (target - protein * 4 - fat * 9) / 4)
        if let override = input.manualOverrides["carbG"] {
            carbs = override
        }
        carbs = round(carbs, to: 5)

        return NutritionResult(bmr: bmr,
                               tdee: tdee,
                               targetCalories: target,
                               proteinG: protein,
                               fatG: fat,
                               carbG: carbs,
                               mealDistribution: defaultMealDistribution,
                               doubleCountGuardApplied: guardApplied,
                               formulaVersion: formulaVersion)
    }

    private static func round(_ value: Double, to step: Double) -> Double {
        guard step > 0 else { return value }
        return (value / step).rounded() * step
    }
}

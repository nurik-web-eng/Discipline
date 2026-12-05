import Foundation

// MARK: - Перечисления домена питания

enum Gender: String, Codable, CaseIterable, Identifiable, Sendable {
    case male
    case female

    var id: String { rawValue }

    var title: String {
        switch self {
        case .male: return "Мужской"
        case .female: return "Женский"
        }
    }
}

enum ActivityLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case sedentary
    case light
    case moderate
    case high
    case veryHigh

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sedentary: return "Сидячий"
        case .light: return "Лёгкая"
        case .moderate: return "Средняя"
        case .high: return "Высокая"
        case .veryHigh: return "Очень высокая"
        }
    }

    var coefficient: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .high: return 1.725
        case .veryHigh: return 1.9
        }
    }

    /// При высокой активности тренировочные калории уже учтены коэффициентом.
    var doubleCountsWorkoutCalories: Bool {
        self == .high || self == .veryHigh
    }
}

enum Goal: String, Codable, CaseIterable, Identifiable, Sendable {
    case lose
    case maintain
    case gain

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lose: return "Похудение"
        case .maintain: return "Поддержание"
        case .gain: return "Набор"
        }
    }

    var factor: Double {
        switch self {
        case .lose: return 0.85
        case .maintain: return 1.0
        case .gain: return 1.10
        }
    }
}

enum MealType: String, Codable, CaseIterable, Identifiable, Sendable {
    case breakfast
    case lunch
    case dinner
    case snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: return "Завтрак"
        case .lunch: return "Обед"
        case .dinner: return "Ужин"
        case .snack: return "Перекус"
        }
    }
}

// MARK: - Вход и выход калькулятора

struct NutritionInput: Sendable {
    var gender: Gender
    var age: Int
    var weightKg: Double
    var heightCm: Double
    var activityLevel: ActivityLevel
    var goal: Goal
    /// Сожжено тренировкой сегодня: из HealthKit или MET-оценка.
    var workoutCaloriesToday: Double?
    /// Силовой день — небольшой плюс к белку.
    var isStrengthDay: Bool
    /// Поля, переопределённые вручную: "targetCalories", "proteinG", "fatG", "carbG".
    var manualOverrides: [String: Double]

    init(gender: Gender,
         age: Int,
         weightKg: Double,
         heightCm: Double,
         activityLevel: ActivityLevel,
         goal: Goal,
         workoutCaloriesToday: Double? = nil,
         isStrengthDay: Bool = false,
         manualOverrides: [String: Double] = [:]) {
        self.gender = gender
        self.age = age
        self.weightKg = weightKg
        self.heightCm = heightCm
        self.activityLevel = activityLevel
        self.goal = goal
        self.workoutCaloriesToday = workoutCaloriesToday
        self.isStrengthDay = isStrengthDay
        self.manualOverrides = manualOverrides
    }
}

struct NutritionResult: Sendable, Equatable {
    var bmr: Double
    var tdee: Double
    var targetCalories: Double
    var proteinG: Double
    var fatG: Double
    var carbG: Double
    var mealDistribution: [MealType: Double]
    var doubleCountGuardApplied: Bool
    var formulaVersion: String
}

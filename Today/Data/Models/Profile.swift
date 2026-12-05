import Foundation
import SwiftData

/// Единственный экземпляр: параметры тела и настройки приложения.
@Model
final class Profile {
    var genderRaw: String
    var age: Int
    var weightKg: Double
    var heightCm: Double
    var activityRaw: String
    var goalRaw: String
    var timezone: String
    /// «Сброс дня»: до 4:00 локального времени считается вчерашний день.
    var dayResetHour: Int
    var language: String
    var themeRaw: String
    var cookingPortions: Int
    var createdAt: Date

    init(gender: Gender = .male,
         age: Int = 14,
         weightKg: Double = 66,
         heightCm: Double = 178,
         activity: ActivityLevel = .moderate,
         goal: Goal = .maintain,
         timezone: String = TimeZone.current.identifier,
         dayResetHour: Int = 4,
         language: String = "en",
         theme: String = "dark",
         cookingPortions: Int = 3) {
        self.genderRaw = gender.rawValue
        self.age = age
        self.weightKg = weightKg
        self.heightCm = heightCm
        self.activityRaw = activity.rawValue
        self.goalRaw = goal.rawValue
        self.timezone = timezone
        self.dayResetHour = dayResetHour
        self.language = language
        self.themeRaw = theme
        self.cookingPortions = cookingPortions
        self.createdAt = Date()
    }

    var gender: Gender {
        get { Gender(rawValue: genderRaw) ?? .male }
        set { genderRaw = newValue.rawValue }
    }

    var activity: ActivityLevel {
        get { ActivityLevel(rawValue: activityRaw) ?? .moderate }
        set { activityRaw = newValue.rawValue }
    }

    var goal: Goal {
        get { Goal(rawValue: goalRaw) ?? .maintain }
        set { goalRaw = newValue.rawValue }
    }

    func nutritionInput(workoutCalories: Double? = nil,
                        isStrengthDay: Bool = false,
                        overrides: [String: Double] = [:]) -> NutritionInput {
        NutritionInput(gender: gender,
                       age: age,
                       weightKg: weightKg,
                       heightCm: heightCm,
                       activityLevel: activity,
                       goal: goal,
                       workoutCaloriesToday: workoutCalories,
                       isStrengthDay: isStrengthDay,
                       manualOverrides: overrides)
    }
}

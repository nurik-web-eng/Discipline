import Foundation
import SwiftData

// MARK: - Перечисления

enum Unit: String, Codable, CaseIterable, Identifiable, Sendable {
    case gram
    case milliliter
    case piece

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gram: return "г"
        case .milliliter: return "мл"
        case .piece: return "шт"
        }
    }
}

enum ProductCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case vegetable
    case fruit
    case grain
    case meat
    case dairy
    case readyMeal
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vegetable: return "Овощи"
        case .fruit: return "Фрукты"
        case .grain: return "Крупы"
        case .meat: return "Мясо и рыба"
        case .dairy: return "Молочное"
        case .readyMeal: return "Готовые блюда"
        case .other: return "Другое"
        }
    }
}

enum ProductSource: String, Codable, CaseIterable, Sendable {
    case builtIn
    case openFoodFacts
    case user
}

// MARK: - Продукт

@Model
final class Product {
    var id: UUID
    var name: String
    var categoryRaw: String
    var kcalPer100g: Double
    var proteinPer100g: Double
    var fatPer100g: Double
    var carbsPer100g: Double
    var defaultUnitRaw: String
    /// Для штучных продуктов: помидор ≈ 120 г, яйцо ≈ 55 г.
    var gramsPerPiece: Double?
    var pieceName: String?
    var barcode: String?
    var sourceRaw: String
    var isUserEdited: Bool

    init(name: String,
         category: ProductCategory = .other,
         kcalPer100g: Double,
         proteinPer100g: Double,
         fatPer100g: Double,
         carbsPer100g: Double,
         defaultUnit: Unit = .gram,
         gramsPerPiece: Double? = nil,
         pieceName: String? = nil,
         barcode: String? = nil,
         source: ProductSource = .user,
         isUserEdited: Bool = false) {
        self.id = UUID()
        self.name = name
        self.categoryRaw = category.rawValue
        self.kcalPer100g = kcalPer100g
        self.proteinPer100g = proteinPer100g
        self.fatPer100g = fatPer100g
        self.carbsPer100g = carbsPer100g
        self.defaultUnitRaw = defaultUnit.rawValue
        self.gramsPerPiece = gramsPerPiece
        self.pieceName = pieceName
        self.barcode = barcode
        self.sourceRaw = source.rawValue
        self.isUserEdited = isUserEdited
    }

    var category: ProductCategory {
        get { ProductCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var defaultUnit: Unit {
        get { Unit(rawValue: defaultUnitRaw) ?? .gram }
        set { defaultUnitRaw = newValue.rawValue }
    }

    var source: ProductSource {
        get { ProductSource(rawValue: sourceRaw) ?? .user }
        set { sourceRaw = newValue.rawValue }
    }

    func calories(forGrams grams: Double) -> Double {
        kcalPer100g * grams / 100
    }

    func protein(forGrams grams: Double) -> Double {
        proteinPer100g * grams / 100
    }

    func fat(forGrams grams: Double) -> Double {
        fatPer100g * grams / 100
    }

    func carbs(forGrams grams: Double) -> Double {
        carbsPer100g * grams / 100
    }
}

// MARK: - Запись еды

@Model
final class MealLog {
    var date: Date
    var mealRaw: String
    var productID: UUID?
    var recipeID: UUID?
    var amountGrams: Double?
    var portions: Double?
    var kcal: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    /// Кафе или гости — кладовая не списывается.
    var isOutsideHome: Bool
    var createdAt: Date

    init(date: Date = Date(),
         meal: MealType,
         productID: UUID? = nil,
         recipeID: UUID? = nil,
         amountGrams: Double? = nil,
         portions: Double? = nil,
         kcal: Double = 0,
         protein: Double = 0,
         fat: Double = 0,
         carbs: Double = 0,
         isOutsideHome: Bool = false) {
        self.date = date
        self.mealRaw = meal.rawValue
        self.productID = productID
        self.recipeID = recipeID
        self.amountGrams = amountGrams
        self.portions = portions
        self.kcal = kcal
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.isOutsideHome = isOutsideHome
        self.createdAt = Date()
    }

    var meal: MealType {
        get { MealType(rawValue: mealRaw) ?? .breakfast }
        set { mealRaw = newValue.rawValue }
    }
}

// MARK: - Цель по питанию

@Model
final class NutritionGoal {
    var bmr: Double
    var tdee: Double
    var targetCalories: Double
    var proteinG: Double
    var fatG: Double
    var carbG: Double
    var formulaVersion: String
    var calculatedAt: Date
    /// Ручные переопределения в JSON, чтобы не зависеть от словарей в хранилище.
    var manualOverridesJSON: String

    init(result: NutritionResult, manualOverrides: [String: Double] = [:]) {
        self.bmr = result.bmr
        self.tdee = result.tdee
        self.targetCalories = result.targetCalories
        self.proteinG = result.proteinG
        self.fatG = result.fatG
        self.carbG = result.carbG
        self.formulaVersion = result.formulaVersion
        self.calculatedAt = Date()
        self.manualOverridesJSON = NutritionGoal.encode(manualOverrides)
    }

    var manualOverrides: [String: Double] {
        guard let data = manualOverridesJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: Double].self, from: data) else {
            return [:]
        }
        return decoded
    }

    static func encode(_ overrides: [String: Double]) -> String {
        guard let data = try? JSONEncoder().encode(overrides),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }
}

// MARK: - Вода и вес

@Model
final class WaterLog {
    var date: Date
    var milliliters: Double

    init(date: Date = Date(), milliliters: Double) {
        self.date = date
        self.milliliters = milliliters
    }
}

@Model
final class WeightLog {
    var date: Date
    var weightKg: Double

    init(date: Date = Date(), weightKg: Double) {
        self.date = date
        self.weightKg = weightKg
    }
}

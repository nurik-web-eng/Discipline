import Foundation
import SwiftData

/// Стартовая база продуктов. Курируемая, небольшая — правится в приложении.
enum ProductSeed {

    struct Seed {
        let name: String
        let category: ProductCategory
        let kcal: Double
        let protein: Double
        let fat: Double
        let carbs: Double
        let gramsPerPiece: Double?
        let pieceName: String?
    }

    static let items: [Seed] = [
        // Овощи
        Seed(name: "Помидор", category: .vegetable, kcal: 18, protein: 0.9, fat: 0.2, carbs: 3.7, gramsPerPiece: 120, pieceName: "шт"),
        Seed(name: "Огурец", category: .vegetable, kcal: 15, protein: 0.7, fat: 0.1, carbs: 3.6, gramsPerPiece: 100, pieceName: "шт"),
        Seed(name: "Морковь", category: .vegetable, kcal: 41, protein: 0.9, fat: 0.2, carbs: 9.6, gramsPerPiece: 80, pieceName: "шт"),
        Seed(name: "Капуста белая", category: .vegetable, kcal: 25, protein: 1.3, fat: 0.1, carbs: 5.8, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Лук репчатый", category: .vegetable, kcal: 40, protein: 1.1, fat: 0.1, carbs: 9.3, gramsPerPiece: 70, pieceName: "шт"),
        Seed(name: "Перец болгарский", category: .vegetable, kcal: 27, protein: 1.0, fat: 0.1, carbs: 6.0, gramsPerPiece: 150, pieceName: "шт"),
        Seed(name: "Картофель", category: .vegetable, kcal: 77, protein: 2.0, fat: 0.1, carbs: 17.0, gramsPerPiece: 100, pieceName: "шт"),

        // Фрукты
        Seed(name: "Яблоко", category: .fruit, kcal: 52, protein: 0.3, fat: 0.2, carbs: 14.0, gramsPerPiece: 180, pieceName: "шт"),
        Seed(name: "Банан", category: .fruit, kcal: 89, protein: 1.1, fat: 0.3, carbs: 23.0, gramsPerPiece: 120, pieceName: "шт"),
        Seed(name: "Апельсин", category: .fruit, kcal: 47, protein: 0.9, fat: 0.1, carbs: 12.0, gramsPerPiece: 200, pieceName: "шт"),
        Seed(name: "Груша", category: .fruit, kcal: 57, protein: 0.4, fat: 0.1, carbs: 15.0, gramsPerPiece: 170, pieceName: "шт"),

        // Крупы и хлеб
        Seed(name: "Рис отварной", category: .grain, kcal: 130, protein: 2.7, fat: 0.3, carbs: 28.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Гречка отварная", category: .grain, kcal: 110, protein: 4.0, fat: 1.1, carbs: 21.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Овсянка на воде", category: .grain, kcal: 88, protein: 3.0, fat: 1.7, carbs: 15.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Макароны отварные", category: .grain, kcal: 158, protein: 5.8, fat: 1.1, carbs: 30.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Хлеб пшеничный", category: .grain, kcal: 265, protein: 8.1, fat: 3.3, carbs: 48.0, gramsPerPiece: 30, pieceName: "ломтик"),
        Seed(name: "Хлеб цельнозерновой", category: .grain, kcal: 247, protein: 10.0, fat: 3.4, carbs: 41.0, gramsPerPiece: 30, pieceName: "ломтик"),

        // Мясо, рыба, яйца
        Seed(name: "Куриная грудка", category: .meat, kcal: 165, protein: 31.0, fat: 3.6, carbs: 0.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Говядина", category: .meat, kcal: 250, protein: 26.0, fat: 16.0, carbs: 0.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Свинина", category: .meat, kcal: 263, protein: 27.0, fat: 17.0, carbs: 0.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Фарш говяжий", category: .meat, kcal: 250, protein: 20.0, fat: 18.0, carbs: 0.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Рыба белая", category: .meat, kcal: 100, protein: 20.0, fat: 2.0, carbs: 0.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Яйцо куриное", category: .meat, kcal: 155, protein: 13.0, fat: 11.0, carbs: 1.1, gramsPerPiece: 55, pieceName: "шт"),

        // Молочное
        Seed(name: "Молоко 2.5%", category: .dairy, kcal: 52, protein: 2.9, fat: 2.5, carbs: 4.7, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Творог 5%", category: .dairy, kcal: 121, protein: 17.0, fat: 5.0, carbs: 3.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Сыр твёрдый", category: .dairy, kcal: 350, protein: 25.0, fat: 27.0, carbs: 0.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Йогурт натуральный", category: .dairy, kcal: 60, protein: 4.0, fat: 3.0, carbs: 4.5, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Кефир 2.5%", category: .dairy, kcal: 40, protein: 2.8, fat: 2.5, carbs: 4.0, gramsPerPiece: nil, pieceName: nil),

        // Готовые блюда
        Seed(name: "Плов с курицей", category: .readyMeal, kcal: 180, protein: 8.0, fat: 6.0, carbs: 24.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Борщ", category: .readyMeal, kcal: 60, protein: 2.0, fat: 3.0, carbs: 6.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Пельмени", category: .readyMeal, kcal: 275, protein: 12.0, fat: 14.0, carbs: 25.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Сосиски", category: .readyMeal, kcal: 300, protein: 12.0, fat: 27.0, carbs: 2.0, gramsPerPiece: 50, pieceName: "шт"),
        Seed(name: "Шаурма", category: .readyMeal, kcal: 220, protein: 10.0, fat: 10.0, carbs: 22.0, gramsPerPiece: 250, pieceName: "шт"),
        Seed(name: "Суп куриный", category: .readyMeal, kcal: 45, protein: 3.0, fat: 2.0, carbs: 3.5, gramsPerPiece: nil, pieceName: nil),

        // Прочее
        Seed(name: "Сахар", category: .other, kcal: 400, protein: 0.0, fat: 0.0, carbs: 100.0, gramsPerPiece: 5, pieceName: "ч.л."),
        Seed(name: "Масло растительное", category: .other, kcal: 900, protein: 0.0, fat: 100.0, carbs: 0.0, gramsPerPiece: 5, pieceName: "ч.л."),
        Seed(name: "Майонез", category: .other, kcal: 600, protein: 1.0, fat: 66.0, carbs: 2.0, gramsPerPiece: 5, pieceName: "ч.л."),
        Seed(name: "Орехи грецкие", category: .other, kcal: 600, protein: 15.0, fat: 60.0, carbs: 10.0, gramsPerPiece: nil, pieceName: nil),
        Seed(name: "Мёд", category: .other, kcal: 300, protein: 0.3, fat: 0.0, carbs: 80.0, gramsPerPiece: 20, pieceName: "ч.л.")
    ]

    @discardableResult
    static func seedIfNeeded(context: ModelContext) -> Int {
        let descriptor = FetchDescriptor<Product>()
        let existing = (try? context.fetchCount(descriptor)) ?? 0
        guard existing == 0 else { return 0 }

        for seed in items {
            let product = Product(name: seed.name,
                                  category: seed.category,
                                  kcalPer100g: seed.kcal,
                                  proteinPer100g: seed.protein,
                                  fatPer100g: seed.fat,
                                  carbsPer100g: seed.carbs,
                                  defaultUnit: .gram,
                                  gramsPerPiece: seed.gramsPerPiece,
                                  pieceName: seed.pieceName,
                                  source: .builtIn)
            context.insert(product)
        }

        try? context.save()
        return items.count
    }
}

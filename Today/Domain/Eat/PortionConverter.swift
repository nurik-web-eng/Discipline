import Foundation

/// Перевод количеств: штуки ↔ граммы, килограммы ↔ граммы.
enum PortionConverter {

    static func grams(fromPieces pieces: Double, gramsPerPiece: Double) -> Double {
        pieces * gramsPerPiece
    }

    static func pieces(fromGrams grams: Double, gramsPerPiece: Double) -> Double? {
        guard gramsPerPiece > 0 else { return nil }
        return grams / gramsPerPiece
    }

    static func grams(fromKilograms kilograms: Double) -> Double {
        kilograms * 1000
    }

    static func kilograms(fromGrams grams: Double) -> Double {
        grams / 1000
    }

    /// Приводит введённое количество к граммам с учётом единицы продукта.
    /// Возвращает nil, если для штучного продукта неизвестен вес штуки.
    static func amountInGrams(amount: Double, unit: Unit, gramsPerPiece: Double?) -> Double? {
        switch unit {
        case .gram, .milliliter:
            return amount
        case .piece:
            guard let gramsPerPiece else { return nil }
            return grams(fromPieces: amount, gramsPerPiece: gramsPerPiece)
        }
    }
}

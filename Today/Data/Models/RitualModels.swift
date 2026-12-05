import Foundation

/// Семь направлений: Eat → Pray → Train → Sleep → Study → Work → Repeat.
enum RitualType: String, CaseIterable, Codable, Identifiable, Sendable {
    case eat
    case pray
    case train
    case sleep
    case study
    case work
    case repeatRitual = "repeat"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .eat: return "Eat"
        case .pray: return "Pray"
        case .train: return "Train"
        case .sleep: return "Sleep"
        case .study: return "Study"
        case .work: return "Work"
        case .repeatRitual: return "Repeat"
        }
    }

    var iconName: String {
        switch self {
        case .eat: return "fork.knife"
        case .pray: return "moon.stars.fill"
        case .train: return "dumbbell.fill"
        case .sleep: return "bed.double.fill"
        case .study: return "book.fill"
        case .work: return "briefcase.fill"
        case .repeatRitual: return "arrow.triangle.2.circlepath"
        }
    }

    var subtitle: String {
        switch self {
        case .eat: return "Еда, калории, вода"
        case .pray: return "Пять намазов, напоминания"
        case .train: return "Тренировки и карта тела"
        case .sleep: return "Сон и карточки дня"
        case .study: return "Школа, оценки, домашка"
        case .work: return "Учебные треки"
        case .repeatRitual: return "Итоги дня и недели"
        }
    }
}

enum DayStatus: String, Codable, CaseIterable, Sendable {
    case done
    case partial
    case skipped
    case missed
    case notConfigured

    var title: String {
        switch self {
        case .done: return "Сделано"
        case .partial: return "Частично"
        case .skipped: return "Пропуск"
        case .missed: return "Пропущено"
        case .notConfigured: return "Не настроено"
        }
    }
}

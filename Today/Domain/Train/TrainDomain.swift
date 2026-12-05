import Foundation
import MuscleMap

// MARK: - Мышцы

/// Наши ключи мышц. Отдельный enum нужен, чтобы хранить их в базе строками
/// и не зависеть от того, какие протоколы реализует MuscleMap.
enum MuscleKey: String, CaseIterable, Identifiable, Sendable {
    case abs
    case biceps
    case calves
    case chest
    case deltoids
    case feet
    case forearm
    case gluteal
    case hamstring
    case hands
    case head
    case knees
    case lowerBack
    case obliques
    case quadriceps
    case rhomboids
    case rotatorCuff
    case serratus
    case tibialis
    case trapezius
    case triceps
    case upperBack

    var id: String { rawValue }

    var muscle: Muscle {
        switch self {
        case .abs: return .abs
        case .biceps: return .biceps
        case .calves: return .calves
        case .chest: return .chest
        case .deltoids: return .deltoids
        case .feet: return .feet
        case .forearm: return .forearm
        case .gluteal: return .gluteal
        case .hamstring: return .hamstring
        case .hands: return .hands
        case .head: return .head
        case .knees: return .knees
        case .lowerBack: return .lowerBack
        case .obliques: return .obliques
        case .quadriceps: return .quadriceps
        case .rhomboids: return .rhomboids
        case .rotatorCuff: return .rotatorCuff
        case .serratus: return .serratus
        case .tibialis: return .tibialis
        case .trapezius: return .trapezius
        case .triceps: return .triceps
        case .upperBack: return .upperBack
        }
    }

    var title: String {
        switch self {
        case .abs: return "Пресс"
        case .biceps: return "Бицепс"
        case .calves: return "Икры"
        case .chest: return "Грудь"
        case .deltoids: return "Плечи"
        case .feet: return "Стопы"
        case .forearm: return "Предплечье"
        case .gluteal: return "Ягодицы"
        case .hamstring: return "Бицепс бедра"
        case .hands: return "Кисти"
        case .head: return "Голова"
        case .knees: return "Колени"
        case .lowerBack: return "Поясница"
        case .obliques: return "Косые"
        case .quadriceps: return "Квадрицепс"
        case .rhomboids: return "Ромбовидные"
        case .rotatorCuff: return "Вращательная манжета"
        case .serratus: return "Зубчатые"
        case .tibialis: return "Передняя голень"
        case .trapezius: return "Трапеция"
        case .triceps: return "Трицепс"
        case .upperBack: return "Спина"
        }
    }

    static func key(for muscle: Muscle) -> MuscleKey? {
        allCases.first { $0.muscle == muscle }
    }
}

// MARK: - Калории тренировки

enum CaloriesFromWorkout {

    /// Если есть точное значение из HealthKit — берём его, иначе оцениваем по MET.
    static func estimate(kind: WorkoutKind,
                         activity: ActivityType?,
                         weightKg: Double,
                         durationMinutes: Int,
                         healthKitCalories: Double? = nil) -> Double {
        if let healthKitCalories, healthKitCalories > 0 {
            return healthKitCalories
        }
        let met = activity?.met ?? (kind == .strength ? 5.0 : 6.0)
        let hours = Double(max(0, durationMinutes)) / 60.0
        return met * weightKg * hours
    }

    /// Какие мышцы грузит активность — чтобы заполнить heatmap без ручного выбора.
    static func muscleLoad(for kind: WorkoutKind, activity: ActivityType?) -> [MuscleKey: Double] {
        guard let activity else {
            return [.chest: 0.6, .upperBack: 0.6, .quadriceps: 0.6, .deltoids: 0.5, .abs: 0.4]
        }

        switch activity {
        case .volleyball:
            return [.quadriceps: 0.8, .calves: 0.7, .deltoids: 0.6, .abs: 0.4]
        case .football:
            return [.quadriceps: 0.9, .hamstring: 0.8, .calves: 0.7, .gluteal: 0.6]
        case .basketball:
            return [.quadriceps: 0.8, .calves: 0.8, .deltoids: 0.5]
        case .skiing:
            return [.quadriceps: 0.8, .gluteal: 0.6, .abs: 0.5, .lowerBack: 0.4]
        case .running:
            return [.quadriceps: 0.8, .calves: 0.7, .hamstring: 0.5]
        case .walking, .stroll:
            return [.quadriceps: 0.4, .calves: 0.4]
        case .strength:
            return [.chest: 0.6, .upperBack: 0.6, .quadriceps: 0.6, .deltoids: 0.5, .abs: 0.4]
        }
    }
}

// MARK: - Heatmap

enum MuscleHeatmapBuilder {

    /// Нормализованная усталость по группам за последние N дней: 0…1.
    static func heatmap(logs: [WorkoutLog],
                        days: Int = 7,
                        now: Date = Date(),
                        calendar: Calendar = .current) -> [MuscleKey: Double] {
        guard let cutoff = calendar.date(byAdding: .day, value: -days, to: now) else { return [:] }

        var totals: [MuscleKey: Double] = [:]
        for log in logs where log.date >= cutoff {
            for (key, value) in log.muscleLoad {
                totals[key, default: 0] += value
            }
        }

        guard let maxValue = totals.values.max(), maxValue > 0 else { return [:] }
        var normalized: [MuscleKey: Double] = [:]
        for (key, value) in totals {
            normalized[key] = min(1.0, value / maxValue)
        }
        return normalized
    }

    /// Для MuscleMap: интенсивность в целых 0…4.
    static func intensities(from heatmap: [MuscleKey: Double]) -> [Muscle: Int] {
        var result: [Muscle: Int] = [:]
        for (key, value) in heatmap {
            result[key.muscle] = Int((value * 4).rounded())
        }
        return result
    }
}

// MARK: - Предложение тренировки

enum WorkoutSuggestionEngine {

    /// Группы, которые давно не получали нагрузки.
    static func coldMuscles(heatmap: [MuscleKey: Double], threshold: Double = 0.35) -> [MuscleKey] {
        MuscleKey.allCases.filter { (heatmap[$0] ?? 0) < threshold }
    }

    static func suggest(for cold: [MuscleKey], exercises: [Exercise], limit: Int = 4) -> [Exercise] {
        let coldSet = Set(cold)
        let scored = exercises.map { exercise -> (exercise: Exercise, score: Int) in
            let hits = exercise.primaryMuscles.filter { coldSet.contains($0) }.count
            return (exercise, hits)
        }
        return scored
            .filter { $0.score > 0 }
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0.exercise }
    }
}

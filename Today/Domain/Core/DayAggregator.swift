import Foundation

// MARK: - Входные данные дня

struct DayInputs {
    var loggedMeals: Set<MealType> = []
    var prayerStatuses: [PrayerStatus] = []
    var hasWorkout: Bool = false
    var hasSleepLog: Bool = false
    var pendingHomework: Int = 0
    var hasStudyActivity: Bool = false
    var hasDailyTopic: Bool = false
    var hasReflection: Bool = false
}

// MARK: - Агрегатор дня

enum DayAggregator {

    static func status(for ritual: RitualType, inputs: DayInputs) -> DayStatus {
        switch ritual {
        case .eat:
            return mealStatus(inputs.loggedMeals)

        case .pray:
            return prayerStatus(inputs.prayerStatuses)

        case .train:
            return inputs.hasWorkout ? .done : .missed

        case .sleep:
            return inputs.hasSleepLog ? .done : .missed

        case .study:
            if !inputs.hasStudyActivity && inputs.pendingHomework == 0 { return .notConfigured }
            return inputs.pendingHomework == 0 ? .done : .partial

        case .work:
            return inputs.hasDailyTopic ? .done : .missed

        case .repeatRitual:
            return inputs.hasReflection ? .done : .missed
        }
    }

    private static func mealStatus(_ meals: Set<MealType>) -> DayStatus {
        let required: Set<MealType> = [.breakfast, .lunch, .dinner]
        if meals.isEmpty { return .notConfigured }
        if required.isSubset(of: meals) { return .done }
        if !meals.isDisjoint(with: required) { return .partial }
        return .missed
    }

    private static func prayerStatus(_ statuses: [PrayerStatus]) -> DayStatus {
        guard !statuses.isEmpty else { return .notConfigured }
        let good = statuses.filter { $0 == .done || $0 == .skippedExcused }.count
        if good == statuses.count { return .done }
        if good > 0 { return .partial }
        return .missed
    }
}

// MARK: - Серии

enum StreakCalculator {

    /// Статусы от старых к новым, последний — сегодня.
    /// Пропуск с отметкой серию не рвёт, пропуск без отметки — рвёт.
    static func currentStreak(_ days: [DayStatus]) -> Int {
        var streak = 0
        for status in days.reversed() {
            switch status {
            case .done, .skipped:
                streak += 1
            case .notConfigured:
                continue
            case .missed, .partial:
                return streak
            }
        }
        return streak
    }

    static func longestStreak(_ days: [DayStatus]) -> Int {
        var best = 0
        var current = 0
        for status in days {
            switch status {
            case .done, .skipped:
                current += 1
                best = max(best, current)
            case .notConfigured:
                continue
            case .missed, .partial:
                current = 0
            }
        }
        return best
    }
}

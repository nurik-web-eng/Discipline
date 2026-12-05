import Foundation

/// Собирает данные дня из логов и считает серии. Одна логика на Stats и Discipline.
struct StreakDataSource {
    var meals: [MealLog] = []
    var prayers: [PrayerLog] = []
    var workouts: [WorkoutLog] = []
    var sleeps: [SleepLog] = []
    var homework: [Homework] = []
    var topics: [DailyTopic] = []
    var reflections: [Reflection] = []
    var grades: [Grade] = []
    var slots: [ScheduleSlot] = []

    func inputs(for day: Date, calendar: Calendar = .current) -> DayInputs {
        var result = DayInputs()

        result.loggedMeals = Set(meals.filter { calendar.isDate($0.date, inSameDayAs: day) }.map(\.meal))

        let dayPrayers = prayers.filter { calendar.isDate($0.date, inSameDayAs: day) }
        result.prayerStatuses = Prayer.obligatory.compactMap { prayer in
            dayPrayers.first { $0.prayer == prayer }?.status
        }

        result.hasWorkout = workouts.contains { calendar.isDate($0.date, inSameDayAs: day) }
        result.hasSleepLog = sleeps.contains { calendar.isDate($0.date, inSameDayAs: day) }
        result.hasDailyTopic = topics.contains { calendar.isDate($0.date, inSameDayAs: day) }
        result.hasReflection = reflections.contains { calendar.isDate($0.date, inSameDayAs: day) }

        result.pendingHomework = homework.filter { !$0.isDone && $0.dueDate <= day }.count
        let weekday = WeekdayNames.number(for: day, calendar: calendar)
        result.hasStudyActivity = !slots.filter { $0.weekday == weekday }.isEmpty
            || grades.contains { calendar.isDate($0.date, inSameDayAs: day) }

        return result
    }

    func statuses(for ritual: RitualType, days: Int = 30, calendar: Calendar = .current, now: Date = Date()) -> [DayStatus] {
        var result: [DayStatus] = []
        for offset in (0..<days).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: now) else { continue }
            result.append(DayAggregator.status(for: ritual, inputs: inputs(for: day, calendar: calendar)))
        }
        return result
    }

    func streaks(for ritual: RitualType,
                 days: Int = 30,
                 calendar: Calendar = .current,
                 now: Date = Date()) -> (current: Int, longest: Int) {
        let statuses = statuses(for: ritual, days: days, calendar: calendar, now: now)
        return (StreakCalculator.currentStreak(statuses), StreakCalculator.longestStreak(statuses))
    }
}

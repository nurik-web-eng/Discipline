import SwiftUI
import SwiftData

struct Sparkline: View {
    let values: [Double]

    var body: some View {
        Canvas { context, size in
            guard values.count > 1,
                  let minValue = values.min(),
                  let maxValue = values.max(),
                  maxValue > minValue else { return }

            var path = Path()
            for (index, value) in values.enumerated() {
                let x = size.width * CGFloat(index) / CGFloat(values.count - 1)
                let y = size.height * (1 - CGFloat((value - minValue) / (maxValue - minValue)))
                if index == 0 {
                    path.move(to: CGPoint(x: x, y: y))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
            context.stroke(path, with: .color(Theme.accent), lineWidth: 2)
        }
    }
}

struct StatsView: View {
    @Query private var profiles: [Profile]
    @Query(sort: \MealLog.date) private var meals: [MealLog]
    @Query(sort: \WaterLog.date) private var waters: [WaterLog]
    @Query(sort: \WeightLog.date) private var weights: [WeightLog]
    @Query(sort: \PrayerLog.date) private var prayers: [PrayerLog]
    @Query(sort: \WorkoutLog.date) private var workouts: [WorkoutLog]
    @Query(sort: \SleepLog.date) private var sleeps: [SleepLog]
    @Query(sort: \Homework.dueDate) private var homework: [Homework]
    @Query(sort: \DailyTopic.date) private var topics: [DailyTopic]
    @Query(sort: \Reflection.date) private var reflections: [Reflection]
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \Grade.date) private var grades: [Grade]
    @Query private var slots: [ScheduleSlot]

    private let calendar = Calendar.current

    private var target: NutritionResult? {
        profiles.first.map { NutritionCalculator.calculate($0.nutritionInput()) }
    }

    private var lastWeek: [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: -$0, to: Date()) }
    }

    var body: some View {
        NavigationStack {
            List {
                streaksSection
                bodySection
                nutritionSection
                prayersSection
                workoutsSection
                gradesSection
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .navigationTitle("Статистика")
        }
    }

    // MARK: - Серии

    private var streaksSection: some View {
        Section("Серии") {
            ForEach(RitualType.allCases) { ritual in
                let streak = streaks(for: ritual)

                HStack(spacing: 10) {
                    Image(systemName: ritual.iconName)
                        .foregroundStyle(Theme.color(for: ritual))
                    Text(ritual.title)
                    Spacer()
                    Text("\(streak.current) / \(streak.longest)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(streak.current > 0 ? Theme.accent : Theme.muted)
                }
            }
        }
    }

    private func streaks(for ritual: RitualType) -> (current: Int, longest: Int) {
        var statuses: [DayStatus] = []
        for offset in (0..<30).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { continue }
            statuses.append(DayAggregator.status(for: ritual, inputs: inputs(for: day)))
        }
        return (StreakCalculator.currentStreak(statuses), StreakCalculator.longestStreak(statuses))
    }

    private func inputs(for day: Date) -> DayInputs {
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

    // MARK: - Тело

    private var bodySection: some View {
        Section("Тело") {
            if let last = weights.last {
                HStack {
                    Text("Вес")
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Text(String(format: "%.1f кг", last.weightKg))
                        .font(.subheadline.monospacedDigit())
                }

                if weights.count > 1 {
                    Sparkline(values: weights.suffix(30).map(\.weightKg))
                        .frame(height: 56)
                }
            } else {
                Text("Нет записей веса")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: - Питание

    private var nutritionSection: some View {
        Section("Питание за 7 дней") {
            if let target {
                LabeledContent("Средние калории",
                               value: "\(Int(averageKcal)) / \(Int(target.targetCalories)) ккал")
            } else {
                Text("Заполни профиль, чтобы видеть норму")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            LabeledContent("Средняя вода", value: "\(Int(averageWater)) мл")
        }
    }

    private var averageKcal: Double {
        let dayMeals = meals.filter { meal in lastWeek.contains { calendar.isDate($0, inSameDayAs: meal.date) } }
        var byDay: [Date: Double] = [:]
        for meal in dayMeals {
            let day = calendar.startOfDay(for: meal.date)
            byDay[day, default: 0] += meal.kcal
        }
        guard !byDay.isEmpty else { return 0 }
        return byDay.values.reduce(0, +) / Double(byDay.count)
    }

    private var averageWater: Double {
        let dayWaters = waters.filter { log in lastWeek.contains { calendar.isDate($0, inSameDayAs: log.date) } }
        var byDay: [Date: Double] = [:]
        for log in dayWaters {
            let day = calendar.startOfDay(for: log.date)
            byDay[day, default: 0] += log.milliliters
        }
        guard !byDay.isEmpty else { return 0 }
        return byDay.values.reduce(0, +) / Double(byDay.count)
    }

    // MARK: - Намазы

    private var prayersSection: some View {
        Section("Намазы за 7 дней") {
            let weekPrayers = prayers.filter { log in lastWeek.contains { calendar.isDate($0, inSameDayAs: log.date) } }
            let done = weekPrayers.filter { $0.status == .done }.count
            let excused = weekPrayers.filter { $0.status == .skippedExcused }.count
            let total = 5 * 7

            LabeledContent("Совершено", value: "\(done) из \(total)")
            LabeledContent("Уважительный пропуск", value: "\(excused)")
            LabeledContent("Процент", value: "\(done * 100 / max(1, total))%")
        }
    }

    // MARK: - Тренировки

    private var workoutsSection: some View {
        Section("Тренировки за 7 дней") {
            let weekWorkouts = workouts.filter { log in lastWeek.contains { calendar.isDate($0, inSameDayAs: log.date) } }

            LabeledContent("Тренировок", value: "\(weekWorkouts.count)")
            LabeledContent("Минут", value: "\(weekWorkouts.reduce(0) { $0 + $1.durationMinutes })")
            LabeledContent("Сожжено", value: "\(Int(weekWorkouts.reduce(0) { $0 + $1.activeCalories })) ккал")
        }
    }

    // MARK: - Оценки

    private var gradesSection: some View {
        Section("Оценки") {
            if subjects.isEmpty {
                Text("Пока нет предметов")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            ForEach(subjects) { subject in
                let subjectGrades = grades.filter { $0.subjectID == subject.id }
                HStack {
                    Text(subject.name)
                    Spacer()
                    if subjectGrades.isEmpty {
                        Text("—").foregroundStyle(Theme.muted)
                    } else {
                        Text(String(format: "%.1f → %d",
                                    GradeCalculator.weightedAverage(subjectGrades),
                                    GradeCalculator.termGrade(subjectGrades)))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Theme.study)
                    }
                }
            }
        }
    }
}

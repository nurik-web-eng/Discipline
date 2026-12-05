import SwiftUI
import SwiftData
import MuscleMap

enum WeekdayNames {
    static let fullNames = ["", "Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота", "Воскресенье"]
    static let shortNames = ["", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    static func full(_ number: Int) -> String {
        guard number >= 1, number < fullNames.count else { return "" }
        return fullNames[number]
    }

    static func short(_ number: Int) -> String {
        guard number >= 1, number < shortNames.count else { return "" }
        return shortNames[number]
    }

    /// 1 — понедельник … 7 — воскресенье.
    static func today(calendar: Calendar = .current) -> Int {
        number(for: Date(), calendar: calendar)
    }

    static func number(for date: Date, calendar: Calendar = .current) -> Int {
        let weekday = calendar.component(.weekday, from: date)
        return weekday == 1 ? 7 : weekday - 1
    }
}

struct TrainView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(sort: \WorkoutLog.date, order: .reverse) private var logs: [WorkoutLog]
    @Query(sort: \WorkoutSchedule.startMinutes) private var schedules: [WorkoutSchedule]
    @Query private var profiles: [Profile]

    @State private var side: BodySide = .front
    @State private var selected: Muscle?
    @State private var showingLog = false
    @State private var showingSchedule = false

    private var heatmap: [MuscleKey: Double] {
        MuscleHeatmapBuilder.heatmap(logs: logs)
    }

    private var cold: [MuscleKey] {
        WorkoutSuggestionEngine.coldMuscles(heatmap: heatmap)
    }

    private var suggestions: [Exercise] {
        WorkoutSuggestionEngine.suggest(for: cold, exercises: exercises)
    }

    private var filteredExercises: [Exercise] {
        guard let selected, let key = MuscleKey.key(for: selected) else { return exercises }
        return exercises.filter {
            $0.primaryMuscles.contains(key) || $0.secondaryMuscles.contains(key)
        }
    }

    private var todaySchedules: [WorkoutSchedule] {
        schedules.filter { $0.weekday == WeekdayNames.today() }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.gap) {
                addRowCard
                todayCard
                bodyCard
                suggestionCard
                exercisesCard
            }
            .padding(Theme.padding)
        }
        .screenBackground()
        .navigationTitle("Train")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingLog) {
            WorkoutLogView()
        }
        .sheet(isPresented: $showingSchedule) {
            WorkoutScheduleView()
        }
    }

    // MARK: - Быстрые действия

    private var addRowCard: some View {
        HStack(spacing: 12) {
            AddRowButton(title: "Записать тренировку", icon: "plus.circle.fill", tint: Theme.train) {
                showingLog = true
            }
            AddRowButton(title: "Расписание", icon: "calendar", tint: Theme.muted) {
                showingSchedule = true
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.border, lineWidth: 1)
        )
    }

    // MARK: - Сегодня

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Сегодня")
                .font(.headline)

            if let planned = todaySchedules.first {
                Text(planned.activity?.title ?? planned.kind.title)
                    .font(.title3.weight(.semibold))
                Text("\(planned.startLabel) · \(planned.durationMinutes) мин")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            } else if let last = logs.first {
                Text("Последняя: \(last.title)")
                    .font(.subheadline)
                Text("\(last.durationMinutes) мин · \(Int(last.activeCalories)) ккал")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            } else {
                Text("Расписание пустое — добавь тренировку через плюс")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard()
    }

    // MARK: - Карта тела

    private var bodyCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Карта тела")
                    .font(.headline)
                Spacer()
                Picker("Сторона", selection: $side) {
                    Text("Спереди").tag(BodySide.front)
                    Text("Сзади").tag(BodySide.back)
                }
                .pickerStyle(.segmented)
                .frame(width: 170)
            }

            BodyView(gender: .male, side: side)
                .intensities(MuscleHeatmapBuilder.intensities(from: heatmap))
                .bodyStyle(.neon)
                .onMuscleSelected { muscle, _ in
                    selected = (selected == muscle) ? nil : muscle
                }
                .frame(height: 360)

            if let selected {
                Text("Выбрана: \(selected.displayName). Упражнения ниже.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            } else {
                Text("Тапни по мышце — покажу упражнения. Цвет показывает усталость за неделю.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
        }
        .surfaceCard()
    }

    // MARK: - Предложение

    private var suggestionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Предложи тренировку")
                .font(.headline)

            if suggestions.isEmpty {
                Text("Всё в работе — сегодня можно отдохнуть.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            } else {
                ForEach(suggestions) { exercise in
                    exerciseRow(exercise)
                }
            }
        }
        .surfaceCard()
    }

    // MARK: - Упражнения

    private var exercisesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(selected == nil ? "Все упражнения" : "Упражнения")
                    .font(.headline)
                Spacer()
                Text("\(filteredExercises.count)")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }

            ForEach(filteredExercises) { exercise in
                exerciseRow(exercise)
            }
        }
        .surfaceCard()
    }

    private func exerciseRow(_ exercise: Exercise) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: exercise.iconName)
                .foregroundStyle(Theme.train)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.subheadline)
                Text(exercise.primaryMuscles.map(\.title).joined(separator: ", "))
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                if !exercise.details.isEmpty {
                    Text(exercise.details)
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                }
            }

            Spacer()

            Text(exercise.difficultyTitle)
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 2)
    }
}

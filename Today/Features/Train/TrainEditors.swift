import SwiftUI
import SwiftData

// MARK: - Запись тренировки

struct WorkoutLogView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [Profile]

    @State private var kind: WorkoutKind = .activity
    @State private var activity: ActivityType = .volleyball
    @State private var duration = 60

    private var weight: Double { profiles.first?.weightKg ?? 70 }

    private var effectiveActivity: ActivityType? {
        switch kind {
        case .activity: return activity
        case .cardio: return .running
        case .strength: return .strength
        }
    }

    private var calories: Double {
        CaloriesFromWorkout.estimate(kind: kind,
                                     activity: effectiveActivity,
                                     weightKg: weight,
                                     durationMinutes: duration)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Тип") {
                    Picker("Тип", selection: $kind) {
                        ForEach(WorkoutKind.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if kind == .activity {
                        Picker("Что было", selection: $activity) {
                            ForEach(ActivityType.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                    }
                }

                Section("Длительность") {
                    Stepper("\(duration) мин", value: $duration, in: 10...240, step: 5)
                }

                Section("Результат") {
                    LabeledContent("Сожжено", value: "\(Int(calories)) ккал")
                    Text("Считается по MET и твоему весу \(Int(weight)) кг.")
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                }
            }
            .navigationTitle("Тренировка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                }
            }
        }
    }

    private func save() {
        let log = WorkoutLog(kind: kind,
                             activity: effectiveActivity,
                             durationMinutes: duration,
                             activeCalories: calories,
                             muscleLoad: CaloriesFromWorkout.muscleLoad(for: kind, activity: effectiveActivity))
        context.insert(log)
        try? context.save()
        dismiss()
    }
}

// MARK: - Расписание тренировок

struct WorkoutScheduleView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutSchedule.startMinutes) private var schedules: [WorkoutSchedule]

    @State private var showingEditor = false

    var body: some View {
        List {
            ForEach(1...7, id: \.self) { day in
                let items = schedules.filter { $0.weekday == day }

                if !items.isEmpty {
                    Section(WeekdayNames.full(day)) {
                        ForEach(items) { slot in
                            HStack {
                                Text(slot.startLabel)
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.muted)
                                Text(slot.activity?.title ?? slot.kind.title)
                                Spacer()
                                Text("\(slot.durationMinutes) мин")
                                    .font(.caption)
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                context.delete(items[index])
                            }
                            try? context.save()
                        }
                    }
                }
            }

            Section {
                Button("Добавить тренировку") { showingEditor = true }
            }
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Расписание")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditor) {
            WorkoutSlotEditor()
        }
    }
}

struct WorkoutSlotEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var weekday = WeekdayNames.today()
    @State private var time = Date()
    @State private var duration = 60
    @State private var kind: WorkoutKind = .strength
    @State private var activity: ActivityType = .volleyball
    @State private var didPrepare = false

    var body: some View {
        NavigationStack {
            Form {
                Section("День") {
                    Picker("День недели", selection: $weekday) {
                        ForEach(1...7, id: \.self) { day in
                            Text(WeekdayNames.full(day)).tag(day)
                        }
                    }
                }

                Section("Время") {
                    DatePicker("Начало", selection: $time, displayedComponents: .hourAndMinute)
                    Stepper("Длительность: \(duration) мин", value: $duration, in: 15...180, step: 5)
                }

                Section("Тип") {
                    Picker("Тип", selection: $kind) {
                        ForEach(WorkoutKind.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if kind == .activity {
                        Picker("Активность", selection: $activity) {
                            ForEach(ActivityType.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Новая тренировка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                }
            }
            .onAppear {
                guard !didPrepare else { return }
                didPrepare = true
                var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                components.hour = 18
                components.minute = 0
                time = Calendar.current.date(from: components) ?? Date()
            }
        }
    }

    private func save() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        let minutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)

        let slot = WorkoutSchedule(weekday: weekday,
                                   startMinutes: minutes,
                                   durationMinutes: duration,
                                   kind: kind,
                                   activity: kind == .activity ? activity : nil)
        context.insert(slot)
        try? context.save()
        dismiss()
    }
}

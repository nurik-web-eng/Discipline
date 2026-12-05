import SwiftUI
import SwiftData

// MARK: - Предмет

struct SubjectEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var teacher = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Предмет") {
                    TextField("Алгебра", text: $name)
                }

                Section("Учитель") {
                    TextField("Необязательно", text: $teacher)
                }

                Section {
                    Text("Веса по умолчанию: контрольная 2, ответ 1,5, проект 2, домашняя 1.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Новый предмет")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        let subject = Subject(name: title,
                              teacher: teacher,
                              gradeWeights: ["контрольная": 2, "ответ": 1.5, "проект": 2, "домашняя": 1])
        context.insert(subject)
        try? context.save()
        dismiss()
    }
}

// MARK: - Оценка

struct GradeEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Subject.name) private var subjects: [Subject]

    @State private var subjectID: UUID?
    @State private var value = 5
    @State private var workType = "домашняя"
    @State private var date = Date()

    private let workTypes = ["домашняя", "контрольная", "ответ", "проект", "самостоятельная"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Предмет") {
                    Picker("Предмет", selection: $subjectID) {
                        Text("Без предмета").tag(UUID?.none)
                        ForEach(subjects) { subject in
                            Text(subject.name).tag(UUID?.some(subject.id))
                        }
                    }
                }

                Section("Оценка") {
                    Picker("Оценка", selection: $value) {
                        ForEach(1...5, id: \.self) { mark in
                            Text("\(mark)").tag(mark)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("Тип работы", selection: $workType) {
                        ForEach(workTypes, id: \.self) { type in
                            Text(type).tag(type)
                        }
                    }

                    DatePicker("Дата", selection: $date, displayedComponents: .date)
                }
            }
            .navigationTitle("Новая оценка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(subjectID == nil)
                }
            }
        }
    }

    private func save() {
        guard let subjectID else { return }
        let subject = subjects.first { $0.id == subjectID }
        let weight = GradeCalculator.weight(for: workType, subject: subject)

        let grade = Grade(subjectID: subjectID, date: date, value: value, workType: workType, weight: weight)
        context.insert(grade)
        try? context.save()
        dismiss()
    }
}

// MARK: - Домашка

struct HomeworkEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Subject.name) private var subjects: [Subject]

    @State private var subjectID: UUID?
    @State private var text = ""
    @State private var dueDate = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("Предмет") {
                    Picker("Предмет", selection: $subjectID) {
                        Text("Без предмета").tag(UUID?.none)
                        ForEach(subjects) { subject in
                            Text(subject.name).tag(UUID?.some(subject.id))
                        }
                    }
                }

                Section("Задание") {
                    TextField("Номер задания или тема", text: $text, axis: .vertical)
                        .lineLimit(2...4)
                    DatePicker("Сдать до", selection: $dueDate, displayedComponents: .date)
                }
            }
            .navigationTitle("Новая домашка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || subjectID == nil)
                }
            }
        }
    }

    private func save() {
        guard let subjectID else { return }
        let title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        context.insert(Homework(subjectID: subjectID, text: title, dueDate: dueDate))
        try? context.save()
        dismiss()
    }
}

// MARK: - Урок

struct SlotEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Subject.name) private var subjects: [Subject]

    @State private var weekday = WeekdayNames.today()
    @State private var start = Date()
    @State private var duration = 45
    @State private var subjectID: UUID?
    @State private var place = ""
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
                    DatePicker("Начало", selection: $start, displayedComponents: .hourAndMinute)
                    Stepper("Длительность: \(duration) мин", value: $duration, in: 20...120, step: 5)
                }

                Section("Предмет") {
                    Picker("Предмет", selection: $subjectID) {
                        Text("Без предмета").tag(UUID?.none)
                        ForEach(subjects) { subject in
                            Text(subject.name).tag(UUID?.some(subject.id))
                        }
                    }
                }

                Section("Кабинет") {
                    TextField("214", text: $place)
                }
            }
            .navigationTitle("Новый урок")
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
                components.hour = 8
                components.minute = 30
                start = Calendar.current.date(from: components) ?? Date()
            }
        }
    }

    private func save() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: start)
        let minutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)

        let slot = ScheduleSlot(weekday: weekday,
                                startMinutes: minutes,
                                endMinutes: minutes + duration,
                                subjectID: subjectID,
                                place: place)
        context.insert(slot)
        try? context.save()
        dismiss()
    }
}

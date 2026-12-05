import SwiftUI
import SwiftData

struct StudyView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \Grade.date, order: .reverse) private var grades: [Grade]
    @Query(sort: \Homework.dueDate) private var homework: [Homework]
    @Query(sort: \ScheduleSlot.startMinutes) private var slots: [ScheduleSlot]

    @State private var sheet: Sheet?

    enum Sheet: String, Identifiable {
        case subject
        case grade
        case homework
        case slot

        var id: String { rawValue }
    }

    private var todaySlots: [ScheduleSlot] {
        slots.filter { $0.weekday == WeekdayNames.today() }
    }

    private var pendingHomework: [Homework] {
        homework.filter { !$0.isDone }
    }

    var body: some View {
        List {
            Section {
                AddRowButton(title: "Добавить предмет") { sheet = .subject }
                AddRowButton(title: "Добавить урок") { sheet = .slot }
                AddRowButton(title: "Добавить оценку") { sheet = .grade }
                AddRowButton(title: "Добавить домашку") { sheet = .homework }
            }

            scheduleSection
            homeworkSection
            gradesSection
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Study")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $sheet) { item in
            switch item {
            case .subject:
                SubjectEditor()
            case .grade:
                GradeEditor()
            case .homework:
                HomeworkEditor()
            case .slot:
                SlotEditor()
            }
        }
        .task { await rescheduleDigest() }
    }

    // MARK: - Расписание

    private var scheduleSection: some View {
        Section("Сегодня в школе") {
            if todaySlots.isEmpty {
                Text("Уроков нет")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            ForEach(todaySlots) { slot in
                HStack(spacing: 10) {
                    Text(slot.startLabel)
                        .monospacedDigit()
                        .foregroundStyle(Theme.muted)
                    Text(subjectName(for: slot.subjectID))
                    Spacer()
                    if !slot.place.isEmpty {
                        Text(slot.place)
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    context.delete(todaySlots[index])
                }
                try? context.save()
            }
        }
    }

    // MARK: - Домашка

    private var homeworkSection: some View {
        Section("Домашка") {
            if pendingHomework.isEmpty {
                Text("Всё сделано")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            ForEach(pendingHomework) { item in
                HStack(spacing: 10) {
                    Button {
                        toggle(item)
                    } label: {
                        Image(systemName: "circle")
                            .font(.title3)
                            .foregroundStyle(Theme.muted)
                    }
                    .buttonStyle(.borderless)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.text)
                        Text("\(subjectName(for: item.subjectID)) · \(dueLabel(item.dueDate))")
                            .font(.caption2)
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    context.delete(pendingHomework[index])
                }
                try? context.save()
            }
        }
    }

    // MARK: - Оценки

    private var gradesSection: some View {
        Section("Оценки за четверть") {
            if subjects.isEmpty {
                Text("Добавь предмет, чтобы считать средневзвешенную")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            ForEach(subjects) { subject in
                let subjectGrades = grades.filter { $0.subjectID == subject.id }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(subject.name)
                        if !subjectGrades.isEmpty {
                            Text(subjectGrades.prefix(4).map { String($0.value) }.joined(separator: " · "))
                                .font(.caption2)
                                .foregroundStyle(Theme.muted)
                        }
                    }

                    Spacer()

                    if subjectGrades.isEmpty {
                        Text("—")
                            .foregroundStyle(Theme.muted)
                    } else {
                        Text(String(format: "%.1f → %d",
                                    GradeCalculator.weightedAverage(subjectGrades),
                                    GradeCalculator.termGrade(subjectGrades)))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Theme.study)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    context.delete(subjects[index])
                }
                try? context.save()
            }
        }
    }

    // MARK: - Действия

    private func subjectName(for id: UUID?) -> String {
        guard let id, let subject = subjects.first(where: { $0.id == id }) else { return "Урок" }
        return subject.name
    }

    private func toggle(_ item: Homework) {
        item.isDone = true
        try? context.save()
    }

    private func dueLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "сегодня" }
        if calendar.isDateInTomorrow(date) { return "завтра" }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }

    private func rescheduleDigest() async {
        await NotificationPermission.request()
        let plan = StudyDigestPlanner().plan(slots: slots, homework: homework, subjects: subjects)
        try? await StudyNotificationScheduler.shared.apply(plan: plan)
    }
}

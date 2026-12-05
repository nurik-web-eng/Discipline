import SwiftUI
import SwiftData

struct RepeatView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Reflection.date) private var reflections: [Reflection]

    @State private var checks: [GoalCheck] = []
    @State private var note = ""
    @State private var newGoal = ""
    @State private var loaded = false

    private var todayReflection: Reflection? {
        reflections.first {
            Calendar.current.isDateInToday($0.date) && $0.periodRaw == "day"
        }
    }

    var body: some View {
        List {
            Section {
                if checks.isEmpty {
                    Text("Сформулируй 2–3 цели на день. Вечером отметь, что получилось.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }

                ForEach(checks) { check in
                    HStack(spacing: 10) {
                        Button {
                            toggle(check.id)
                        } label: {
                            Image(systemName: check.isAchieved ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(check.isAchieved ? Theme.accent : Theme.muted)
                        }
                        .buttonStyle(.borderless)

                        Text(check.text)
                            .strikethrough(check.isAchieved)
                    }
                }
                .onDelete { offsets in
                    checks.remove(atOffsets: offsets)
                }

                HStack {
                    TextField("Новая цель", text: $newGoal)
                    Button("Добавить") { addGoal() }
                        .buttonStyle(.borderless)
                        .disabled(newGoal.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } header: {
                Text("Чек-лист дня")
            }

            Section("Заметка") {
                TextField("Что получилось, что нет и почему", text: $note, axis: .vertical)
                    .lineLimit(3...8)
            }

            Section {
                Button("Сохранить итог дня") { save() }
            }

            Section("Итоги") {
                LabeledContent("Дней с итогами", value: "\(reflections.count)")
                LabeledContent("Выполнено сегодня",
                               value: "\(checks.filter { $0.isAchieved }.count) из \(checks.count)")
            }
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Repeat")
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true

        if let reflection = todayReflection {
            checks = reflection.checks
            note = reflection.note
        }
    }

    private func toggle(_ id: UUID) {
        guard let index = checks.firstIndex(where: { $0.id == id }) else { return }
        checks[index].isAchieved.toggle()
    }

    private func addGoal() {
        let text = newGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        checks.append(GoalCheck(text: text))
        newGoal = ""
    }

    private func save() {
        if let reflection = todayReflection {
            reflection.setChecks(checks)
            reflection.note = note
        } else {
            context.insert(Reflection(date: Date(), period: "day", checks: checks, note: note))
        }
        try? context.save()
    }
}

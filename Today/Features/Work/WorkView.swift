import SwiftUI
import SwiftData

struct WorkView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \LearningTrack.name) private var tracks: [LearningTrack]

    @State private var showingEditor = false

    var body: some View {
        List {
            if tracks.isEmpty {
                Section {
                    Text("Трек — это то, что ты учишь сам: язык, программирование, проект. Расписание, тема дня и цели недели.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
            }

            ForEach(tracks) { track in
                NavigationLink {
                    TrackDetailView(track: track)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(track.name)
                        Text("\(track.kind.title) · \(track.scheduleLabel)")
                            .font(.caption2)
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    context.delete(tracks[index])
                }
                try? context.save()
            }

            Section {
                AddRowButton(title: "Добавить работу") { showingEditor = true }
            }
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Work")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditor) {
            TrackEditor()
        }
    }
}

// MARK: - Новый трек

struct TrackEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var kind: TrackKind = .language
    @State private var place = ""
    @State private var weekday = WeekdayNames.today()
    @State private var start = Date()
    @State private var didPrepare = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Название") {
                    TextField("English", text: $name)
                }

                Section("Тип") {
                    Picker("Тип", selection: $kind) {
                        ForEach(TrackKind.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }

                Section("Когда") {
                    Picker("День недели", selection: $weekday) {
                        ForEach(1...7, id: \.self) { day in
                            Text(WeekdayNames.full(day)).tag(day)
                        }
                    }
                    DatePicker("Начало", selection: $start, displayedComponents: .hourAndMinute)
                }

                Section("Где") {
                    TextField("Необязательно", text: $place)
                }
            }
            .navigationTitle("Новая работа")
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
            .onAppear {
                guard !didPrepare else { return }
                didPrepare = true
                var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                components.hour = 19
                components.minute = 0
                start = Calendar.current.date(from: components) ?? Date()
            }
        }
    }

    private func save() {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        let components = Calendar.current.dateComponents([.hour, .minute], from: start)
        let minutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)

        let track = LearningTrack(name: title,
                                  kind: kind,
                                  place: place,
                                  scheduleRaw: "\(weekday):\(minutes)")
        context.insert(track)
        try? context.save()
        dismiss()
    }
}

// MARK: - Трек

struct TrackDetailView: View {
    let track: LearningTrack

    @Environment(\.modelContext) private var context
    @Query private var topics: [DailyTopic]
    @Query private var goals: [WeeklyGoal]

    @State private var topicDraft = ""
    @State private var newGoal = ""
    @State private var showingAddGoal = false

    private var todayTopic: DailyTopic? {
        LearningEngine.topics(for: track, topics: topics).first
    }

    private var weekGoals: [WeeklyGoal] {
        LearningEngine.goals(for: track, goals: goals)
    }

    var body: some View {
        List {
            Section("Тема сегодня") {
                if let topic = todayTopic {
                    Text(topic.topic)
                } else {
                    HStack {
                        TextField("Что учим сегодня", text: $topicDraft)
                        Button("Записать") { saveTopic() }
                            .buttonStyle(.borderless)
                            .disabled(topicDraft.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }

            Section("Цели недели") {
                if weekGoals.isEmpty {
                    Text("Пока пусто")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }

                ForEach(weekGoals) { goal in
                    HStack(spacing: 10) {
                        Button {
                            goal.isAchieved.toggle()
                            try? context.save()
                        } label: {
                            Image(systemName: goal.isAchieved ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(goal.isAchieved ? Theme.accent : Theme.muted)
                        }
                        .buttonStyle(.borderless)

                        Text(goal.text)
                            .strikethrough(goal.isAchieved)
                    }
                }

                Button("Добавить цель") { showingAddGoal = true }
            }

            Section("Расписание") {
                Text(track.scheduleLabel)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle(track.name)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Новая цель", isPresented: $showingAddGoal) {
            TextField("Выучить 50 слов", text: $newGoal)
            Button("Добавить") { saveGoal() }
            Button("Отмена", role: .cancel) { newGoal = "" }
        }
    }

    private func saveTopic() {
        let value = topicDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }

        context.insert(DailyTopic(trackID: track.id, topic: value))
        try? context.save()
        topicDraft = ""
    }

    private func saveGoal() {
        let value = newGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }

        let start = LearningEngine.weekStart(for: Date())
        context.insert(WeeklyGoal(trackID: track.id, weekStart: start, text: value))
        try? context.save()
        newGoal = ""
    }
}

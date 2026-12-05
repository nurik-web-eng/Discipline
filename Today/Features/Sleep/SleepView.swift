import SwiftUI
import SwiftData

struct SleepView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \SleepLog.date, order: .reverse) private var logs: [SleepLog]

    @State private var settings = SleepSettings()
    @State private var showingSettings = false

    private var markedToday: Bool {
        logs.contains { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.gap) {
                scheduleCard

                if settings.morningCardEnabled {
                    cardView(DailyCardLibrary.card(for: .morning))
                }

                if settings.nightCardEnabled {
                    cardView(DailyCardLibrary.card(for: .night))
                }

                historyCard
            }
            .padding(Theme.padding)
        }
        .screenBackground()
        .navigationTitle("Sleep")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            SleepSettingsView(settings: settings) { updated in
                SleepSettingsStore.save(updated, in: context)
                settings = updated
                Task { await SleepReminderScheduler.reschedule(settings: updated) }
            }
        }
        .task { reload() }
    }

    // MARK: - Расписание

    private var scheduleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Сон")
                    .font(.headline)
                Spacer()
                Image(systemName: "bed.double.fill")
                    .foregroundStyle(Theme.sleep)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(settings.bedtimeLabel)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Image(systemName: "arrow.right")
                    .foregroundStyle(Theme.muted)
                Text(settings.wakeLabel)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }

            Text("\(settings.durationLabel) · напоминание за \(settings.reminderMinutesBefore) мин")
                .font(.caption)
                .foregroundStyle(Theme.muted)

            Button {
                markSleep()
            } label: {
                Label(markedToday ? "Сон отмечен" : "Отметить сон",
                      systemImage: markedToday ? "checkmark.circle.fill" : "circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.sleep)
            .disabled(markedToday)
        }
        .surfaceCard()
    }

    // MARK: - Карточка дня

    private func cardView(_ card: DailyCard) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(card.period.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.sleep)
                Spacer()
                Image(systemName: card.period == .morning ? "sunrise.fill" : "moon.stars.fill")
                    .foregroundStyle(Theme.sleep)
            }

            Text(card.headline)
                .font(.headline)

            Text(card.text)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)

            Text(card.source)
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.padding)
        .background(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                .fill(
                    LinearGradient(colors: [Theme.sleep.opacity(0.28), Theme.surface],
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }

    // MARK: - История

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Последние ночи")
                .font(.headline)

            if logs.isEmpty {
                Text("Пока пусто — отметь первый сон.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            } else {
                ForEach(logs.prefix(5)) { log in
                    HStack {
                        Text(log.date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.subheadline)
                        Spacer()
                        Text("отмечено")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard()
    }

    // MARK: - Действия

    private func reload() {
        settings = SleepSettingsStore.load(from: context)
        Task { await SleepReminderScheduler.reschedule(settings: settings) }
    }

    private func markSleep() {
        context.insert(SleepLog())
        try? context.save()
    }
}

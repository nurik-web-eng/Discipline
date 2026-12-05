import SwiftUI
import SwiftData

struct PrayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \PrayerLog.date) private var logs: [PrayerLog]

    @State private var settings = PrayerSettings()
    @State private var today: PrayerDay?
    @State private var showingSettings = false

    private var todayLogs: [PrayerLog] {
        logs.filter { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.gap) {
                nextCard
                listCard
                infoCard
            }
            .padding(Theme.padding)
        }
        .screenBackground()
        .navigationTitle("Pray")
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
            PrayerSettingsView(settings: settings) { updated in
                PrayerSettingsStore.save(updated, in: context)
                settings = updated
                reload()
            }
        }
        .task { reload() }
    }

    // MARK: - Ближайший намаз

    private var nextCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let upcoming = nextPrayer(from: context.date)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(upcoming?.prayer.title ?? "Намазы")
                        .font(.title3.weight(.semibold))
                    Spacer()
                    Image(systemName: "moon.stars.fill")
                        .foregroundStyle(Theme.pray)
                }

                if let upcoming {
                    Text(countdown(from: context.date, to: upcoming.date))
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("в \(timeText(upcoming.date))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                } else {
                    Text("На сегодня всё прошло")
                        .foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard()
        }
    }

    // MARK: - Список

    private var listCard: some View {
        VStack(spacing: 0) {
            ForEach(Prayer.allCases) { prayer in
                if prayer != .fajr {
                    divider
                }
                row(prayer, isSunrise: prayer == .sunrise)
            }
        }
        .surfaceCard()
    }

    private func row(_ prayer: Prayer, isSunrise: Bool) -> some View {
        let status = status(for: prayer)
        let tint = statusColor(status)

        return HStack(spacing: 10) {
            Image(systemName: isSunrise ? "sun.horizon.fill" : statusIcon(status))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSunrise ? Theme.eat : tint)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 1) {
                Text(prayer.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSunrise ? Theme.muted : Theme.text)

                if !isSunrise && status != .notMarked {
                    Text(status.title)
                        .font(.system(size: 9))
                        .foregroundStyle(tint)
                }
            }

            Spacer()

            Text(today?.time(for: prayer).map(timeText) ?? "—")
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(isSunrise ? Theme.muted : Theme.text)
        }
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !isSunrise else { return }
            cycle(prayer)
        }
    }

    private func statusIcon(_ status: PrayerStatus) -> String {
        switch status {
        case .done: return "checkmark.circle.fill"
        case .skippedExcused: return "minus.circle.fill"
        case .notMarked: return "circle"
        }
    }

    private func statusColor(_ status: PrayerStatus) -> Color {
        switch status {
        case .done: return Theme.accent
        case .skippedExcused: return Theme.warning
        case .notMarked: return Theme.muted
        }
    }

    private func cycle(_ prayer: Prayer) {
        switch status(for: prayer) {
        case .notMarked: mark(prayer, status: .done)
        case .done: mark(prayer, status: .skippedExcused)
        case .skippedExcused: mark(prayer, status: .notMarked)
        }
    }

    private var divider: some View {
        Divider().overlay(Theme.border)
    }

    // MARK: - Настройки под списком

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Расчёт")
                .font(.headline)

            Text(settings.method.title)
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text(settings.madhab.title)
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text(String(format: "Координаты: %.4f, %.4f", settings.latitude, settings.longitude))
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text("Напоминание за \(settings.reminderMinutesBefore) мин")
                .font(.caption)
                .foregroundStyle(Theme.muted)

            if let rule = today?.appliedRule {
                Text("Белые ночи: применено правило «\(rule.title)»")
                    .font(.caption)
                    .foregroundStyle(Theme.eat)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard()
    }

    // MARK: - Действия

    private func status(for prayer: Prayer) -> PrayerStatus {
        todayLogs.first { $0.prayer == prayer }?.status ?? .notMarked
    }

    private func mark(_ prayer: Prayer, status: PrayerStatus) {
        if let existing = todayLogs.first(where: { $0.prayer == prayer }) {
            existing.status = status
        } else {
            context.insert(PrayerLog(prayer: prayer, status: status))
        }
        try? context.save()
    }

    private func nextPrayer(from now: Date) -> (prayer: Prayer, date: Date)? {
        guard let today else { return nil }
        return today.prayerTimes().first { $0.date > now }
    }

    private func reload() {
        settings = PrayerSettingsStore.load(from: context)
        today = PrayerTimesCalculator(settings: settings).day(containing: Date())
        Task { await reschedule() }
    }

    private func reschedule() async {
        _ = await PrayerReminderScheduler.shared.requestAuthorization()
        let plan = PrayerReminderPlanner().plan(settings: settings)
        try? await PrayerReminderScheduler.shared.apply(plan: plan)
    }

    private func countdown(from now: Date, to date: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: settings.timeZoneIdentifier)
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

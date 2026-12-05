import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var context

    @Query private var profiles: [Profile]
    @Query(sort: \MealLog.date) private var meals: [MealLog]
    @Query(sort: \WaterLog.date) private var waters: [WaterLog]
    @Query(sort: \WorkoutLog.date) private var workouts: [WorkoutLog]

    @State private var prayerDay: PrayerDay?

    private var profile: Profile? { profiles.first }

    private var todayMeals: [MealLog] {
        meals.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var consumedKcal: Double { todayMeals.reduce(0) { $0 + $1.kcal } }
    private var consumedProtein: Double { todayMeals.reduce(0) { $0 + $1.protein } }
    private var consumedFat: Double { todayMeals.reduce(0) { $0 + $1.fat } }
    private var consumedCarbs: Double { todayMeals.reduce(0) { $0 + $1.carbs } }

    private var water: Double {
        waters.filter { Calendar.current.isDateInToday($0.date) }.reduce(0) { $0 + $1.milliliters }
    }

    private var goal: NutritionResult? {
        guard let profile else { return nil }
        return NutritionCalculator.calculate(profile.nutritionInput())
    }

    private var nextPrayer: (prayer: Prayer, date: Date)? {
        guard let prayerDay else { return nil }
        return prayerDay.prayerTimes().first { $0.date > Date() }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.gap) {
                    headerRow
                    dialCard
                    nutritionGrid
                    waterRow
                    ritualsStrip
                }
                .padding(Theme.padding)
            }
            .screenBackground()
            .navigationTitle("Сегодня")
            .navigationBarTitleDisplayMode(.inline)
            .task { loadPrayers() }
        }
    }

    // MARK: - Шапка

    private var headerRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.text)
            Text("Eat → Pray → Train → Sleep → Study → Work → Repeat")
                .font(.system(size: 10))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Циферблат + ближайший намаз

    private var dialCard: some View {
        HStack(spacing: 12) {
            DayDialView(events: dialEvents)
                .frame(width: 132, height: 132)

            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                VStack(alignment: .leading, spacing: 3) {
                    Text("БЛИЖАЙШИЙ НАМАЗ")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Theme.muted)

                    if let next = nextPrayer(from: timeline.date) {
                        Text(next.prayer.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.pray)

                        Text(countdown(from: timeline.date, to: next.date))
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Theme.text)

                        Text(timeText(next.date))
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundStyle(Theme.muted)
                    } else {
                        Text("На сегодня всё")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.muted)
                    }

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard()
    }

    private func nextPrayer(from now: Date) -> (prayer: Prayer, date: Date)? {
        guard let prayerDay else { return nil }
        return prayerDay.prayerTimes().first { $0.date > now }
    }

    // MARK: - Питание

    private var nutritionGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.gap),
                            GridItem(.flexible(), spacing: Theme.gap)],
                  spacing: Theme.gap) {
            metricTile(title: "Калории",
                       value: Int(consumedKcal),
                       target: Int(goal?.targetCalories ?? 0),
                       unit: "ккал",
                       tint: Theme.eat)
            metricTile(title: "Белки",
                       value: Int(consumedProtein),
                       target: Int(goal?.proteinG ?? 0),
                       unit: "г",
                       tint: Theme.train)
            metricTile(title: "Жиры",
                       value: Int(consumedFat),
                       target: Int(goal?.fatG ?? 0),
                       unit: "г",
                       tint: Theme.sleep)
            metricTile(title: "Углеводы",
                       value: Int(consumedCarbs),
                       target: Int(goal?.carbG ?? 0),
                       unit: "г",
                       tint: Theme.study)
        }
    }

    private func metricTile(title: String, value: Int, target: Int, unit: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(Theme.muted)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(value)")
                    .font(.system(size: 18, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
                Text("/ \(target) \(unit)")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.muted)
            }

            ThinProgress(value: target > 0 ? Double(value) / Double(target) : 0, tint: tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.border, lineWidth: 1)
        )
    }

    private var waterRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "drop.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.work)
            Text("Вода")
                .font(.system(size: 12))
                .foregroundStyle(Theme.text)
            Spacer()
            Text("\(Int(water)) / 2000 мл")
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(Theme.muted)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.border, lineWidth: 1)
        )
    }

    // MARK: - Ритуалы

    private var ritualsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(RitualType.allCases) { ritual in
                    VStack(spacing: 4) {
                        Image(systemName: ritual.iconName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.color(for: ritual))
                        Text(ritual.title)
                            .font(.system(size: 9))
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(width: 52, height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.surface)
                    )
                }
            }
        }
    }

    // MARK: - Данные

    private func loadPrayers() {
        let settings = PrayerSettingsStore.load(from: context)
        prayerDay = PrayerTimesCalculator(settings: settings).day(containing: Date())
    }

    private var dialEvents: [DialEvent] {
        var events: [DialEvent] = todayMeals.map { meal in
            let components = Calendar.current.dateComponents([.hour, .minute], from: meal.date)
            let start = Double(components.hour ?? 0) + Double(components.minute ?? 0) / 60
            return DialEvent(startHour: start, durationHours: 0.5, color: Theme.eat, icon: "fork.knife")
        }

        if let prayerDay {
            for item in prayerDay.prayerTimes() {
                let components = Calendar.current.dateComponents([.hour, .minute], from: item.date)
                let start = Double(components.hour ?? 0) + Double(components.minute ?? 0) / 60
                events.append(DialEvent(startHour: start, durationHours: 0.4, color: Theme.pray, icon: "moon.stars.fill"))
            }
        }

        for log in workouts where Calendar.current.isDateInToday(log.date) {
            let components = Calendar.current.dateComponents([.hour, .minute], from: log.date)
            let start = Double(components.hour ?? 0) + Double(components.minute ?? 0) / 60
            events.append(DialEvent(startHour: start,
                                    durationHours: Double(log.durationMinutes) / 60.0,
                                    color: Theme.train,
                                    icon: "dumbbell.fill"))
        }

        return events
    }

    private func countdown(from now: Date, to date: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

import SwiftUI
import SwiftData

struct DisciplineView: View {
    @Environment(\.modelContext) private var context

    @Query private var meals: [MealLog]
    @Query private var prayers: [PrayerLog]
    @Query private var workouts: [WorkoutLog]
    @Query private var sleeps: [SleepLog]
    @Query private var homework: [Homework]
    @Query private var topics: [DailyTopic]
    @Query private var reflections: [Reflection]
    @Query private var grades: [Grade]
    @Query private var slots: [ScheduleSlot]

    @State private var streaks: [RitualType: StreakValue] = [:]

    private struct StreakValue {
        let current: Int
        let longest: Int
    }

    private let columns = [
        GridItem(.flexible(), spacing: Theme.gap),
        GridItem(.flexible(), spacing: Theme.gap)
    ]

    private var source: StreakDataSource {
        StreakDataSource(meals: meals,
                         prayers: prayers,
                         workouts: workouts,
                         sleeps: sleeps,
                         homework: homework,
                         topics: topics,
                         reflections: reflections,
                         grades: grades,
                         slots: slots)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: Theme.gap) {
                    ForEach(RitualType.allCases) { ritual in
                        NavigationLink {
                            destination(for: ritual)
                        } label: {
                            tile(ritual)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Theme.padding)
            }
            .screenBackground()
            .navigationTitle("Дисциплина")
            .navigationBarTitleDisplayMode(.large)
            .task { recompute() }
        }
    }

    // MARK: - Плитка

    private func tile(_ ritual: RitualType) -> some View {
        let value = streaks[ritual] ?? StreakValue(current: 0, longest: 0)
        let tint = Theme.color(for: ritual)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                IconBadge(systemName: ritual.iconName, tint: tint, size: 26)
                Spacer()
                Text("\(value.current)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(tint)
                    .monospacedDigit()
            }

            Text(ritual.title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.text)

            Text(ritual.subtitle)
                .font(.system(size: 10))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)

            ThinProgress(value: Double(value.current) / 7.0, tint: tint)

            Text(value.longest > 0 ? "лучшая \(value.longest)" : "нет данных")
                .font(.system(size: 9))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }

    // MARK: - Переходы

    @ViewBuilder
    private func destination(for ritual: RitualType) -> some View {
        switch ritual {
        case .eat: EatView()
        case .pray: PrayView()
        case .train: TrainView()
        case .sleep: SleepView()
        case .study: StudyView()
        case .work: WorkView()
        case .repeatRitual: RepeatView()
        }
    }

    private func recompute() {
        var result: [RitualType: StreakValue] = [:]
        let data = source
        for ritual in RitualType.allCases {
            let value = data.streaks(for: ritual)
            result[ritual] = StreakValue(current: value.current, longest: value.longest)
        }
        streaks = result
    }
}

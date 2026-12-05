import SwiftUI
import SwiftData

struct RootTabView: View {
    @Environment(\.modelContext) private var context

    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Сегодня", systemImage: "circle.dashed") }

            DisciplineView()
                .tabItem { Label("Дисциплина", systemImage: "square.grid.2x2.fill") }

            StatsView()
                .tabItem { Label("Статистика", systemImage: "chart.bar.fill") }

            ProfileView()
                .tabItem { Label("Профиль", systemImage: "person.crop.circle") }
        }
        .tint(Theme.accent)
        .task {
            ProductSeed.seedIfNeeded(context: context)
            ExerciseSeed.seedIfNeeded(context: context)
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(for: AppModels.all, inMemory: true)
}

import SwiftUI
import SwiftData
import MuscleMap

@main
struct TodayApp: App {
    init() {
        BodyView.preloadArtwork()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: AppModels.all)
    }
}

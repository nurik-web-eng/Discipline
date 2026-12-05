import SwiftUI
import SwiftData

struct RootView: View {
    @Query private var profiles: [Profile]

    var body: some View {
        Group {
            if profiles.isEmpty {
                OnboardingView()
            } else {
                RootTabView()
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: AppModels.all, inMemory: true)
}

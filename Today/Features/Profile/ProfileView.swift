import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [Profile]

    @State private var loaded = false
    @State private var gender: Gender = .male
    @State private var age: Double = 14
    @State private var weight: Double = 66
    @State private var height: Double = 178
    @State private var activity: ActivityLevel = .moderate
    @State private var goal: Goal = .maintain
    @State private var message: String?

    private var preview: NutritionResult {
        NutritionCalculator.calculate(
            NutritionInput(gender: gender,
                           age: Int(age),
                           weightKg: weight,
                           heightCm: height,
                           activityLevel: activity,
                           goal: goal)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Тело") {
                    Picker("Пол", selection: $gender) {
                        ForEach(Gender.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }

                    Stepper("Возраст: \(Int(age))", value: $age, in: 10...90)

                    HStack {
                        Text("Вес, кг")
                        Spacer()
                        TextField("66", value: $weight, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                    }

                    HStack {
                        Text("Рост, см")
                        Spacer()
                        TextField("178", value: $height, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                    }

                    Picker("Активность", selection: $activity) {
                        ForEach(ActivityLevel.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }

                    Picker("Цель", selection: $goal) {
                        ForEach(Goal.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }

                Section("Дневные нормы") {
                    LabeledContent("BMR", value: "\(Int(preview.bmr)) ккал")
                    LabeledContent("TDEE", value: "\(Int(preview.tdee)) ккал")
                    LabeledContent("Цель", value: "\(Int(preview.targetCalories)) ккал")
                    LabeledContent("Белки", value: "\(Int(preview.proteinG)) г")
                    LabeledContent("Жиры", value: "\(Int(preview.fatG)) г")
                    LabeledContent("Углеводы", value: "\(Int(preview.carbG)) г")
                }

                Section {
                    Button("Сохранить") { save() }

                    if let message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Профиль")
            .task { load() }
        }
    }

    private func load() {
        guard !loaded, let profile = profiles.first else { return }
        loaded = true
        gender = profile.gender
        age = Double(profile.age)
        weight = profile.weightKg
        height = profile.heightCm
        activity = profile.activity
        goal = profile.goal
    }

    private func save() {
        let profile: Profile
        if let existing = profiles.first {
            profile = existing
        } else {
            profile = Profile()
            context.insert(profile)
        }

        profile.gender = gender
        profile.age = Int(age)
        profile.weightKg = weight
        profile.heightCm = height
        profile.activity = activity
        profile.goal = goal

        try? context.save()
        message = "Сохранено"
    }
}

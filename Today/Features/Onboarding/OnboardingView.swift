import SwiftUI
import SwiftData

/// Первый запуск: приветствие → параметры тела → нормы.
struct OnboardingView: View {
    @Environment(\.modelContext) private var context

    @State private var step = 0
    @State private var gender: Gender = .male
    @State private var age: Double = 14
    @State private var weight: Double = 66
    @State private var height: Double = 178
    @State private var activity: ActivityLevel = .moderate
    @State private var goal: Goal = .maintain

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
        VStack(spacing: 18) {
            header

            Group {
                switch step {
                case 0:
                    welcomeStep
                case 1:
                    bodyStep
                default:
                    resultStep
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            footer
        }
        .padding(20)
        .screenBackground()
    }

    // MARK: - Шаги

    private var header: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? Theme.accent : Theme.surface)
                    .frame(height: 4)
            }
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer(minLength: 12)

            Text("Discipline")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)

            Text("Eat → Pray → Train → Sleep → Study → Work → Repeat")
                .font(.subheadline)
                .foregroundStyle(Theme.accent)

            Text("Приложение считает твою норму калорий и БЖУ. Для этого нужны пол, возраст, вес и рост — они вводятся один раз и меняются в профиле.")
                .font(.footnote)
                .foregroundStyle(Theme.muted)

            Spacer()
        }
    }

    private var bodyStep: some View {
        ScrollView {
            VStack(spacing: Theme.gap) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Параметры")
                        .font(.headline)

                    Picker("Пол", selection: $gender) {
                        ForEach(Gender.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    Stepper("Возраст: \(Int(age))", value: $age, in: 10...90)

                    fieldRow(title: "Вес, кг", value: $weight, placeholder: "66")
                    fieldRow(title: "Рост, см", value: $height, placeholder: "178")

                    HStack {
                        Text("Активность")
                        Spacer()
                        Picker("Активность", selection: $activity) {
                            ForEach(ActivityLevel.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .labelsHidden()
                    }

                    HStack {
                        Text("Цель")
                        Spacer()
                        Picker("Цель", selection: $goal) {
                            ForEach(Goal.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .labelsHidden()
                    }
                }
                .surfaceCard()
            }
        }
    }

    private var resultStep: some View {
        VStack(spacing: Theme.gap) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Твоя норма")
                    .font(.headline)

                statRow("BMR", "\(Int(preview.bmr)) ккал")
                statRow("TDEE", "\(Int(preview.tdee)) ккал")
                statRow("Цель", "\(Int(preview.targetCalories)) ккал")
                Divider().overlay(Theme.border)
                statRow("Белки", "\(Int(preview.proteinG)) г")
                statRow("Жиры", "\(Int(preview.fatG)) г")
                statRow("Углеводы", "\(Int(preview.carbG)) г")
            }
            .surfaceCard()

            Text("Всё это можно изменить в профиле, норма пересчитается сама.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()
        }
        .padding(.top, 12)
    }

    private var footer: some View {
        HStack {
            if step > 0 {
                Button("Назад") {
                    step -= 1
                }
                .foregroundStyle(Theme.muted)
            }

            Spacer()

            Button(step == 2 ? "Начать" : "Дальше") {
                if step == 2 {
                    finish()
                } else {
                    step += 1
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
        }
    }

    // MARK: - Компоненты

    private func fieldRow(title: String, value: Binding<Double>, placeholder: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(placeholder, value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(Theme.muted)
            Spacer()
            Text(value)
                .font(.subheadline.monospacedDigit())
        }
    }

    private func finish() {
        let profile = Profile(gender: gender,
                              age: Int(age),
                              weightKg: weight,
                              heightCm: height,
                              activity: activity,
                              goal: goal)
        context.insert(profile)
        try? context.save()
    }
}

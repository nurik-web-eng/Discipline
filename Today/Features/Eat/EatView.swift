import SwiftUI
import SwiftData
import Foundation

struct EatView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MealLog.date) private var meals: [MealLog]
    @Query private var products: [Product]
    @Query private var profiles: [Profile]

    @State private var showingLog = false

    private var today: [MealLog] {
        meals.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var yesterday: [MealLog] {
        meals.filter { Calendar.current.isDateInYesterday($0.date) }
    }

    private var kcal: Double { today.reduce(0) { $0 + $1.kcal } }
    private var protein: Double { today.reduce(0) { $0 + $1.protein } }
    private var fat: Double { today.reduce(0) { $0 + $1.fat } }
    private var carbs: Double { today.reduce(0) { $0 + $1.carbs } }

    private var goal: NutritionResult? {
        profiles.first.map { NutritionCalculator.calculate($0.nutritionInput()) }
    }

    var body: some View {
        List {
            Section {
                AddRowButton(title: "Записать еду") { showingLog = true }
            }

            Section("Итого за день") {
                if let goal {
                    totalRow("Калории", "\(Int(kcal)) / \(Int(goal.targetCalories)) ккал")
                    totalRow("Белки", "\(Int(protein)) / \(Int(goal.proteinG)) г")
                    totalRow("Жиры", "\(Int(fat)) / \(Int(goal.fatG)) г")
                    totalRow("Углеводы", "\(Int(carbs)) / \(Int(goal.carbG)) г")
                } else {
                    Text("Заполни профиль, чтобы видеть нормы")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
            }

            ForEach(MealType.allCases) { type in
                let items = today.filter { $0.meal == type }

                if !items.isEmpty {
                    Section(type.title) {
                        ForEach(items) { meal in
                            mealRow(meal)
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                context.delete(items[index])
                            }
                            try? context.save()
                        }
                    }
                }
            }

            if today.isEmpty {
                Section {
                    Text("Сегодня пока ничего не записано.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
            }

            if !yesterday.isEmpty {
                Section {
                    Button("Повторить вчера (\(yesterday.count))") {
                        repeatYesterday()
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Eat")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingLog) {
            LogMealView()
        }
    }

    private func totalRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Theme.muted)
        }
    }

    private func mealRow(_ meal: MealLog) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(productName(for: meal))
                Text("\(Int(meal.amountGrams ?? 0)) г · \(timeText(meal.date))")
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Text("\(Int(meal.kcal)) ккал")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
        }
    }

    private func productName(for meal: MealLog) -> String {
        guard let id = meal.productID,
              let product = products.first(where: { $0.id == id }) else {
            return "Запись"
        }
        return product.name
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func repeatYesterday() {
        for meal in yesterday {
            let copy = MealLog(date: Date(),
                               meal: meal.meal,
                               productID: meal.productID,
                               amountGrams: meal.amountGrams,
                               portions: meal.portions,
                               kcal: meal.kcal,
                               protein: meal.protein,
                               fat: meal.fat,
                               carbs: meal.carbs,
                               isOutsideHome: meal.isOutsideHome)
            context.insert(copy)
        }
        try? context.save()
    }
}

import SwiftUI
import SwiftData
import Foundation

struct LogMealView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Product.name) private var products: [Product]

    @State private var mealType: MealType = .breakfast
    @State private var search = ""
    @State private var selected: Product?
    @State private var amount: Double = 100
    @State private var unit: Unit = .gram

    private var filtered: [Product] {
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return products }
        return products.filter { $0.name.lowercased().contains(query) }
    }

    private var grams: Double {
        guard let selected else { return 0 }
        return PortionConverter.amountInGrams(amount: amount, unit: unit, gramsPerPiece: selected.gramsPerPiece) ?? 0
    }

    private var kcal: Double { selected?.calories(forGrams: grams) ?? 0 }
    private var protein: Double { selected?.protein(forGrams: grams) ?? 0 }
    private var fat: Double { selected?.fat(forGrams: grams) ?? 0 }
    private var carbs: Double { selected?.carbs(forGrams: grams) ?? 0 }

    var body: some View {
        NavigationStack {
            Form {
                Section("Приём") {
                    Picker("Приём", selection: $mealType) {
                        ForEach(MealType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if let selected {
                    Section("Продукт") {
                        HStack {
                            Text(selected.name)
                            Spacer()
                            Button("Изменить") {
                                self.selected = nil
                                search = ""
                            }
                            .font(.caption)
                        }
                    }

                    Section("Количество") {
                        if selected.gramsPerPiece != nil {
                            Picker("Единица", selection: $unit) {
                                Text("граммы").tag(Unit.gram)
                                Text(selected.pieceName ?? "шт").tag(Unit.piece)
                            }
                            .pickerStyle(.segmented)
                        }

                        HStack {
                            Text(unit == .piece ? (selected.pieceName ?? "шт") : "граммы")
                            Spacer()
                            TextField("100", value: $amount, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 90)
                        }

                        Text("≈ \(Int(grams)) г")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }

                    Section("Итого") {
                        LabeledContent("Калории", value: "\(Int(kcal)) ккал")
                        LabeledContent("Белки", value: String(format: "%.1f г", protein))
                        LabeledContent("Жиры", value: String(format: "%.1f г", fat))
                        LabeledContent("Углеводы", value: String(format: "%.1f г", carbs))
                    }
                } else {
                    Section("Продукт") {
                        TextField("Поиск", text: $search)

                        ForEach(filtered) { product in
                            Button {
                                choose(product)
                            } label: {
                                HStack {
                                    Text(product.name)
                                        .foregroundStyle(Theme.text)
                                    Spacer()
                                    Text("\(Int(product.kcalPer100g)) ккал / 100 г")
                                        .font(.caption)
                                        .foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Записать еду")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(selected == nil || grams <= 0)
                }
            }
        }
    }

    private func choose(_ product: Product) {
        selected = product
        if let perPiece = product.gramsPerPiece, perPiece > 0 {
            unit = .piece
            amount = 1
        } else {
            unit = .gram
            amount = 100
        }
    }

    private func save() {
        guard let selected, grams > 0 else { return }

        let log = MealLog(date: Date(),
                          meal: mealType,
                          productID: selected.id,
                          amountGrams: grams,
                          kcal: kcal,
                          protein: protein,
                          fat: fat,
                          carbs: carbs)
        context.insert(log)
        try? context.save()
        dismiss()
    }
}

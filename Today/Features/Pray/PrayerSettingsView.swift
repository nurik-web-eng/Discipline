import SwiftUI

struct PrayerSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: PrayerSettings
    private let onSave: (PrayerSettings) -> Void

    init(settings: PrayerSettings, onSave: @escaping (PrayerSettings) -> Void) {
        _draft = State(initialValue: settings)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Координаты") {
                    HStack {
                        Text("Широта")
                        Spacer()
                        TextField("54.7388", value: $draft.latitude, format: .number)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                    }

                    HStack {
                        Text("Долгота")
                        Spacer()
                        TextField("55.9721", value: $draft.longitude, format: .number)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                    }

                    TextField("Часовой пояс", text: $draft.timeZoneIdentifier)
                }

                Section("Расчёт") {
                    Picker("Метод", selection: $draft.method) {
                        ForEach(CalculationMethod.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }

                    Picker("Аср", selection: $draft.madhab) {
                        ForEach(Madhab.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }

                    Picker("Белые ночи", selection: $draft.highLatitudeRule) {
                        ForEach(HighLatitudeRule.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }

                Section("Поправки, минуты") {
                    ForEach(Prayer.obligatory) { prayer in
                        Stepper("\(prayer.title): \(draft.offset(for: prayer))",
                                value: offsetBinding(for: prayer),
                                in: -30...30)
                    }
                }

                Section("Напоминания") {
                    Stepper("За \(draft.reminderMinutesBefore) мин",
                            value: $draft.reminderMinutesBefore,
                            in: 0...60,
                            step: 5)

                    Toggle("В момент намаза", isOn: $draft.remindAtPrayerTime)
                    Toggle("Утренний азан", isOn: $draft.fajrSpecialAdhan)
                    Toggle("Напоминание о джума", isOn: $draft.jumuahReminder)
                }
            }
            .navigationTitle("Намаз")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        onSave(draft)
                        dismiss()
                    }
                }
            }
        }
    }

    private func offsetBinding(for prayer: Prayer) -> Binding<Int> {
        Binding(
            get: { draft.offset(for: prayer) },
            set: { draft.setOffset($0, for: prayer) }
        )
    }
}

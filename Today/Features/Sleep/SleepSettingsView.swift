import SwiftUI

struct SleepSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: SleepSettings
    private let onSave: (SleepSettings) -> Void

    init(settings: SleepSettings, onSave: @escaping (SleepSettings) -> Void) {
        _draft = State(initialValue: settings)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Время") {
                    Stepper("Отбой: \(draft.bedtimeLabel)", value: bedtimeBinding, in: 0...1425, step: 15)
                    Stepper("Подъём: \(draft.wakeLabel)", value: wakeBinding, in: 0...1425, step: 15)
                    LabeledContent("Длительность", value: draft.durationLabel)
                }

                Section("Напоминание") {
                    Stepper("За \(draft.reminderMinutesBefore) мин",
                            value: $draft.reminderMinutesBefore,
                            in: 0...120,
                            step: 10)
                }

                Section("Карточки") {
                    Toggle("Утренняя карточка", isOn: $draft.morningCardEnabled)
                    Toggle("Ночная карточка", isOn: $draft.nightCardEnabled)
                }
            }
            .navigationTitle("Сон")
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

    private var bedtimeBinding: Binding<Int> {
        Binding(
            get: { draft.bedtimeHour * 60 + draft.bedtimeMinute },
            set: {
                draft.bedtimeHour = $0 / 60
                draft.bedtimeMinute = $0 % 60
            }
        )
    }

    private var wakeBinding: Binding<Int> {
        Binding(
            get: { draft.wakeHour * 60 + draft.wakeMinute },
            set: {
                draft.wakeHour = $0 / 60
                draft.wakeMinute = $0 % 60
            }
        )
    }
}

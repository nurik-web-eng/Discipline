import Foundation
import SwiftData

// MARK: - Перечисления

enum WorkoutKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case strength
    case cardio
    case activity

    var id: String { rawValue }

    var title: String {
        switch self {
        case .strength: return "Силовая"
        case .cardio: return "Кардио"
        case .activity: return "Активность"
        }
    }
}

enum ActivityType: String, Codable, CaseIterable, Identifiable, Sendable {
    case volleyball
    case football
    case basketball
    case skiing
    case running
    case walking
    case stroll
    case strength

    var id: String { rawValue }

    var title: String {
        switch self {
        case .volleyball: return "Волейбол"
        case .football: return "Футбол"
        case .basketball: return "Баскетбол"
        case .skiing: return "Лыжи"
        case .running: return "Бег"
        case .walking: return "Ходьба"
        case .stroll: return "Прогулка"
        case .strength: return "Силовая"
        }
    }

    var met: Double {
        switch self {
        case .volleyball: return 4.0
        case .football: return 7.7
        case .basketball: return 6.3
        case .skiing: return 7.2
        case .running: return 8.2
        case .walking: return 3.5
        case .stroll: return 2.8
        case .strength: return 5.0
        }
    }
}

enum LogSource: String, Codable, CaseIterable, Sendable {
    case manual
    case healthKit
}

// MARK: - Упражнение

@Model
final class Exercise {
    var id: UUID
    var name: String
    var iconName: String
    /// Ключи мышц через запятую: "chest,triceps".
    var primaryRaw: String
    var secondaryRaw: String
    var difficulty: Int
    var details: String
    var isBuiltIn: Bool

    init(name: String,
         iconName: String = "figure.strengthtraining.traditional",
         primary: [MuscleKey],
         secondary: [MuscleKey] = [],
         difficulty: Int = 3,
         details: String = "",
         isBuiltIn: Bool = true) {
        self.id = UUID()
        self.name = name
        self.iconName = iconName
        self.primaryRaw = primary.map(\.rawValue).joined(separator: ",")
        self.secondaryRaw = secondary.map(\.rawValue).joined(separator: ",")
        self.difficulty = difficulty
        self.details = details
        self.isBuiltIn = isBuiltIn
    }

    var primaryMuscles: [MuscleKey] {
        primaryRaw.split(separator: ",").compactMap { MuscleKey(rawValue: String($0)) }
    }

    var secondaryMuscles: [MuscleKey] {
        secondaryRaw.split(separator: ",").compactMap { MuscleKey(rawValue: String($0)) }
    }

    var difficultyTitle: String {
        switch difficulty {
        case 1...2: return "легко"
        case 3: return "средне"
        default: return "тяжело"
        }
    }
}

// MARK: - Расписание тренировок

@Model
final class WorkoutSchedule {
    var id: UUID
    var weekday: Int
    var startMinutes: Int
    var durationMinutes: Int
    var kindRaw: String
    var activityRaw: String?
    var reminderMinutesBefore: Int

    init(weekday: Int,
         startMinutes: Int,
         durationMinutes: Int = 60,
         kind: WorkoutKind = .strength,
         activity: ActivityType? = nil,
         reminderMinutesBefore: Int = 15) {
        self.id = UUID()
        self.weekday = weekday
        self.startMinutes = startMinutes
        self.durationMinutes = durationMinutes
        self.kindRaw = kind.rawValue
        self.activityRaw = activity?.rawValue
        self.reminderMinutesBefore = reminderMinutesBefore
    }

    var kind: WorkoutKind {
        get { WorkoutKind(rawValue: kindRaw) ?? .strength }
        set { kindRaw = newValue.rawValue }
    }

    var activity: ActivityType? {
        get { activityRaw.flatMap(ActivityType.init(rawValue:)) }
        set { activityRaw = newValue?.rawValue }
    }

    var startLabel: String {
        String(format: "%02d:%02d", startMinutes / 60, startMinutes % 60)
    }
}

// MARK: - Лог тренировки

@Model
final class WorkoutLog {
    var date: Date
    var kindRaw: String
    var activityRaw: String?
    var durationMinutes: Int
    var activeCalories: Double
    var distanceMeters: Double?
    /// Нагрузка по мышцам: "chest:1.0,triceps:0.5".
    var muscleLoadRaw: String
    var sourceRaw: String

    init(date: Date = Date(),
         kind: WorkoutKind,
         activity: ActivityType? = nil,
         durationMinutes: Int,
         activeCalories: Double,
         distanceMeters: Double? = nil,
         muscleLoad: [MuscleKey: Double] = [:],
         source: LogSource = .manual) {
        self.date = date
        self.kindRaw = kind.rawValue
        self.activityRaw = activity?.rawValue
        self.durationMinutes = durationMinutes
        self.activeCalories = activeCalories
        self.distanceMeters = distanceMeters
        self.muscleLoadRaw = muscleLoad
            .map { "\($0.key.rawValue):\($0.value)" }
            .joined(separator: ",")
        self.sourceRaw = source.rawValue
    }

    var kind: WorkoutKind {
        get { WorkoutKind(rawValue: kindRaw) ?? .strength }
        set { kindRaw = newValue.rawValue }
    }

    var activity: ActivityType? {
        get { activityRaw.flatMap(ActivityType.init(rawValue:)) }
        set { activityRaw = newValue?.rawValue }
    }

    var muscleLoad: [MuscleKey: Double] {
        var result: [MuscleKey: Double] = [:]
        for pair in muscleLoadRaw.split(separator: ",") {
            let parts = pair.split(separator: ":")
            guard parts.count == 2,
                  let key = MuscleKey(rawValue: String(parts[0])),
                  let value = Double(parts[1]) else { continue }
            result[key] = value
        }
        return result
    }

    var title: String {
        activity?.title ?? kind.title
    }
}

// MARK: - Стартовые упражнения

enum ExerciseSeed {

    struct Seed {
        let name: String
        let primary: [MuscleKey]
        let secondary: [MuscleKey]
        let difficulty: Int
        let details: String
    }

    static let items: [Seed] = [
        Seed(name: "Жим лёжа", primary: [.chest], secondary: [.triceps, .deltoids], difficulty: 3,
             details: "Лёжа на скамье, штанга к груди, локти под 45°."),
        Seed(name: "Отжимания", primary: [.chest], secondary: [.triceps, .abs], difficulty: 2,
             details: "Корпус прямой, грудь к полу, локти не разводить."),
        Seed(name: "Разведения гантелей", primary: [.chest], secondary: [.deltoids], difficulty: 2,
             details: "Лёжа, руки чуть согнуты, разведение до уровня груди."),
        Seed(name: "Подтягивания", primary: [.upperBack], secondary: [.biceps, .forearm], difficulty: 4,
             details: "Хват чуть шире плеч, тянуть грудь к перекладине."),
        Seed(name: "Тяга штанги в наклоне", primary: [.upperBack], secondary: [.biceps, .lowerBack], difficulty: 3,
             details: "Спина прямая, тяга к поясу."),
        Seed(name: "Тяга верхнего блока", primary: [.upperBack], secondary: [.biceps], difficulty: 2,
             details: "Тянуть к груди, не раскачиваться."),
        Seed(name: "Становая тяга", primary: [.lowerBack, .hamstring], secondary: [.gluteal, .upperBack], difficulty: 5,
             details: "Спина прямая, штанга вдоль ног, толчок пятками."),
        Seed(name: "Гиперэкстензия", primary: [.lowerBack], secondary: [.gluteal], difficulty: 2,
             details: "Подъём корпуса до прямой линии, без рывка."),
        Seed(name: "Приседания со штангой", primary: [.quadriceps], secondary: [.gluteal, .abs], difficulty: 4,
             details: "Колени по носкам, таз назад, спина прямая."),
        Seed(name: "Выпады", primary: [.quadriceps], secondary: [.gluteal, .hamstring], difficulty: 3,
             details: "Шаг вперёд, колено не выходит за носок."),
        Seed(name: "Жим ногами", primary: [.quadriceps], secondary: [.gluteal], difficulty: 2,
             details: "Не выпрямлять колени до конца."),
        Seed(name: "Румынская тяга", primary: [.hamstring], secondary: [.gluteal, .lowerBack], difficulty: 3,
             details: "Таз назад, штанга скользит по ногам."),
        Seed(name: "Подъём на носки", primary: [.calves], secondary: [], difficulty: 1,
             details: "Полная амплитуда, пауза вверху."),
        Seed(name: "Жим стоя", primary: [.deltoids], secondary: [.triceps], difficulty: 3,
             details: "Пресс напряжён, не прогибать поясницу."),
        Seed(name: "Махи гантелями в стороны", primary: [.deltoids], secondary: [], difficulty: 2,
             details: "До уровня плеч, локти чуть согнуты."),
        Seed(name: "Подъём штанги на бицепс", primary: [.biceps], secondary: [.forearm], difficulty: 2,
             details: "Локти у корпуса, без раскачки."),
        Seed(name: "Молотки", primary: [.biceps], secondary: [.forearm], difficulty: 2,
             details: "Нейтральный хват, медленный негатив."),
        Seed(name: "Французский жим", primary: [.triceps], secondary: [], difficulty: 3,
             details: "Локти смотрят вверх, разгибание до конца."),
        Seed(name: "Отжимания на брусьях", primary: [.triceps], secondary: [.chest], difficulty: 4,
             details: "Корпус вертикально — акцент на трицепс."),
        Seed(name: "Планка", primary: [.abs], secondary: [.lowerBack], difficulty: 2,
             details: "Тело в линию, таз не провисает."),
        Seed(name: "Скручивания", primary: [.abs], secondary: [.obliques], difficulty: 1,
             details: "Подъём лопаток, поясница на полу."),
        Seed(name: "Подъём ног в висе", primary: [.abs], secondary: [.quadriceps], difficulty: 4,
             details: "Без раскачки, колени к груди."),
        Seed(name: "Боковая планка", primary: [.obliques], secondary: [.abs], difficulty: 2,
             details: "Локоть под плечом, таз вверх."),
        Seed(name: "Шраги", primary: [.trapezius], secondary: [], difficulty: 1,
             details: "Плечи вверх, без вращения."),
        Seed(name: "Бег", primary: [.quadriceps, .calves], secondary: [.hamstring, .gluteal], difficulty: 3,
             details: "Короткий шаг, приземление под центром."),
        Seed(name: "Скакалка", primary: [.calves], secondary: [.quadriceps], difficulty: 2,
             details: "Прыжки на носках, кисти работают."),
        Seed(name: "Волейбол", primary: [.quadriceps, .deltoids], secondary: [.calves, .abs], difficulty: 3,
             details: "Прыжки, подачи, приём — общая нагрузка."),
        Seed(name: "Футбол", primary: [.quadriceps, .hamstring], secondary: [.calves, .gluteal], difficulty: 4,
             details: "Бег с ускорениями, удары."),
        Seed(name: "Плавание", primary: [.upperBack, .deltoids], secondary: [.abs, .chest], difficulty: 3,
             details: "Дыхание в воду, длинный гребок."),
        Seed(name: "Растяжка", primary: [.hamstring, .quadriceps], secondary: [.lowerBack], difficulty: 1,
             details: "Плавно, до лёгкого натяжения, без пружин.")
    ]

    @discardableResult
    static func seedIfNeeded(context: ModelContext) -> Int {
        let descriptor = FetchDescriptor<Exercise>()
        let existing = (try? context.fetchCount(descriptor)) ?? 0
        guard existing == 0 else { return 0 }

        for item in items {
            let exercise = Exercise(name: item.name,
                                    primary: item.primary,
                                    secondary: item.secondary,
                                    difficulty: item.difficulty,
                                    details: item.details,
                                    isBuiltIn: true)
            context.insert(exercise)
        }

        try? context.save()
        return items.count
    }
}

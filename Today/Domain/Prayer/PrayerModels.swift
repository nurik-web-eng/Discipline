import Foundation
import SwiftData

// MARK: - Намазы

enum Prayer: String, CaseIterable, Codable, Identifiable, Sendable {
    case fajr
    case sunrise
    case dhuhr
    case asr
    case maghrib
    case isha

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fajr: return "Фаджр"
        case .sunrise: return "Восход"
        case .dhuhr: return "Зухр"
        case .asr: return "Аср"
        case .maghrib: return "Магриб"
        case .isha: return "Иша"
        }
    }

    var isPrayer: Bool { self != .sunrise }

    static var obligatory: [Prayer] { allCases.filter { $0.isPrayer } }
}

enum PrayerStatus: String, Codable, CaseIterable, Sendable {
    case done
    case skippedExcused
    case notMarked

    var title: String {
        switch self {
        case .done: return "Совершил"
        case .skippedExcused: return "Пропуск"
        case .notMarked: return "Не отмечено"
        }
    }
}

enum CalculationMethod: String, Codable, CaseIterable, Identifiable, Sendable {
    case muslimWorldLeague
    case ummAlQura
    case alAzhar
    case karachi
    case isna

    var id: String { rawValue }

    var title: String {
        switch self {
        case .muslimWorldLeague: return "Всемирная исламская лига (18° / 17°)"
        case .ummAlQura: return "Умм аль-Кура (18,5°, Иша +90 мин)"
        case .alAzhar: return "Аль-Азхар (19,5° / 17,5°)"
        case .karachi: return "Карачи (18° / 18°)"
        case .isna: return "ISNA (15° / 15°)"
        }
    }

    var fajrAngle: Double {
        switch self {
        case .muslimWorldLeague: return 18.0
        case .ummAlQura: return 18.5
        case .alAzhar: return 19.5
        case .karachi: return 18.0
        case .isna: return 15.0
        }
    }

    var ishaAngle: Double {
        switch self {
        case .muslimWorldLeague: return 17.0
        case .ummAlQura: return 0.0
        case .alAzhar: return 17.5
        case .karachi: return 18.0
        case .isna: return 15.0
        }
    }

    var ishaMinutesAfterMaghrib: Int? {
        self == .ummAlQura ? 90 : nil
    }
}

enum Madhab: String, Codable, CaseIterable, Identifiable, Sendable {
    case hanafi
    case shafii

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hanafi: return "Ханафитский (тень ×2)"
        case .shafii: return "Шафиитский (тень ×1)"
        }
    }

    var shadowFactor: Double { self == .hanafi ? 2.0 : 1.0 }
}

enum HighLatitudeRule: String, Codable, CaseIterable, Identifiable, Sendable {
    case angleBased
    case middleOfNight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .angleBased: return "По углу"
        case .middleOfNight: return "Середина ночи"
        }
    }
}

// MARK: - Настройки

struct PrayerSettings: Codable, Equatable, Sendable {
    var latitude: Double
    var longitude: Double
    var timeZoneIdentifier: String
    var method: CalculationMethod
    var madhab: Madhab
    var highLatitudeRule: HighLatitudeRule
    /// Поправки в минутах по каждому намазу.
    var offsets: [String: Int]
    var reminderMinutesBefore: Int
    var remindAtPrayerTime: Bool
    var fajrSpecialAdhan: Bool
    var jumuahReminder: Bool

    init(latitude: Double = 54.7388,
         longitude: Double = 55.9721,
         timeZoneIdentifier: String = "Asia/Yekaterinburg",
         method: CalculationMethod = .muslimWorldLeague,
         madhab: Madhab = .hanafi,
         highLatitudeRule: HighLatitudeRule = .angleBased,
         offsets: [String: Int] = [:],
         reminderMinutesBefore: Int = 15,
         remindAtPrayerTime: Bool = true,
         fajrSpecialAdhan: Bool = true,
         jumuahReminder: Bool = true) {
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneIdentifier = timeZoneIdentifier
        self.method = method
        self.madhab = madhab
        self.highLatitudeRule = highLatitudeRule
        self.offsets = offsets
        self.reminderMinutesBefore = reminderMinutesBefore
        self.remindAtPrayerTime = remindAtPrayerTime
        self.fajrSpecialAdhan = fajrSpecialAdhan
        self.jumuahReminder = jumuahReminder
    }

    func offset(for prayer: Prayer) -> Int {
        offsets[prayer.rawValue] ?? 0
    }

    mutating func setOffset(_ minutes: Int, for prayer: Prayer) {
        offsets[prayer.rawValue] = minutes
    }
}

// MARK: - Хранение настроек в Ritual

@Model
final class Ritual {
    var typeRaw: String
    var isEnabled: Bool
    var settingsJSON: Data

    init(type: RitualType, isEnabled: Bool = true, settingsJSON: Data = Data()) {
        self.typeRaw = type.rawValue
        self.isEnabled = isEnabled
        self.settingsJSON = settingsJSON
    }

    var type: RitualType {
        RitualType(rawValue: typeRaw) ?? .eat
    }
}

enum PrayerSettingsStore {

    static func ritual(in context: ModelContext) -> Ritual {
        let descriptor = FetchDescriptor<Ritual>()
        let all = (try? context.fetch(descriptor)) ?? []
        if let existing = all.first(where: { $0.typeRaw == RitualType.pray.rawValue }) {
            return existing
        }
        let created = Ritual(type: .pray)
        context.insert(created)
        try? context.save()
        return created
    }

    static func load(from context: ModelContext) -> PrayerSettings {
        let stored = ritual(in: context)
        guard !stored.settingsJSON.isEmpty,
              let decoded = try? JSONDecoder().decode(PrayerSettings.self, from: stored.settingsJSON) else {
            return PrayerSettings()
        }
        return decoded
    }

    static func save(_ settings: PrayerSettings, in context: ModelContext) {
        let stored = ritual(in: context)
        stored.settingsJSON = (try? JSONEncoder().encode(settings)) ?? Data()
        try? context.save()
    }
}

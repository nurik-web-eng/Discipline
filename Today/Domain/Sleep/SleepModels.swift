import Foundation
import SwiftData

// MARK: - Настройки сна

struct SleepSettings: Codable, Equatable, Sendable {
    var bedtimeHour: Int
    var bedtimeMinute: Int
    var wakeHour: Int
    var wakeMinute: Int
    var reminderMinutesBefore: Int
    var morningCardEnabled: Bool
    var nightCardEnabled: Bool

    init(bedtimeHour: Int = 23,
         bedtimeMinute: Int = 0,
         wakeHour: Int = 5,
         wakeMinute: Int = 0,
         reminderMinutesBefore: Int = 30,
         morningCardEnabled: Bool = true,
         nightCardEnabled: Bool = true) {
        self.bedtimeHour = bedtimeHour
        self.bedtimeMinute = bedtimeMinute
        self.wakeHour = wakeHour
        self.wakeMinute = wakeMinute
        self.reminderMinutesBefore = reminderMinutesBefore
        self.morningCardEnabled = morningCardEnabled
        self.nightCardEnabled = nightCardEnabled
    }

    var bedtimeLabel: String {
        String(format: "%02d:%02d", bedtimeHour, bedtimeMinute)
    }

    var wakeLabel: String {
        String(format: "%02d:%02d", wakeHour, wakeMinute)
    }

    /// Длительность сна в часах и минутах.
    var durationMinutes: Int {
        let wake = wakeHour * 60 + wakeMinute
        let bed = bedtimeHour * 60 + bedtimeMinute
        let diff = wake - bed
        return diff >= 0 ? diff : diff + 24 * 60
    }

    var durationLabel: String {
        "\(durationMinutes / 60) ч \(durationMinutes % 60) мин"
    }
}

// MARK: - Хранение

enum SleepSettingsStore {

    static func ritual(in context: ModelContext) -> Ritual {
        let descriptor = FetchDescriptor<Ritual>()
        let all = (try? context.fetch(descriptor)) ?? []
        if let existing = all.first(where: { $0.typeRaw == RitualType.sleep.rawValue }) {
            return existing
        }
        let created = Ritual(type: .sleep)
        context.insert(created)
        try? context.save()
        return created
    }

    static func load(from context: ModelContext) -> SleepSettings {
        let stored = ritual(in: context)
        guard !stored.settingsJSON.isEmpty,
              let decoded = try? JSONDecoder().decode(SleepSettings.self, from: stored.settingsJSON) else {
            return SleepSettings()
        }
        return decoded
    }

    static func save(_ settings: SleepSettings, in context: ModelContext) {
        let stored = ritual(in: context)
        stored.settingsJSON = (try? JSONEncoder().encode(settings)) ?? Data()
        try? context.save()
    }
}

// MARK: - Карточки дня

enum CardPeriod: String, Codable, Sendable {
    case morning
    case night

    var title: String {
        switch self {
        case .morning: return "Утро"
        case .night: return "Вечер"
        }
    }
}

struct DailyCard: Identifiable, Sendable {
    let id: String
    let period: CardPeriod
    let headline: String
    let text: String
    let source: String
}

/// Локальная коллекция. Тексты — переводы с указанием источника,
/// чтобы не тащить в приложение «хадисы из интернета» без ссылки.
enum DailyCardLibrary {

    static let morning: [DailyCard] = [
        DailyCard(id: "m1",
                  period: .morning,
                  headline: "После пробуждения",
                  text: "Аль-хамду ли-Лляхи-ллязи ахьяна ба‘да ма аматана ва иляйхи-н-нушур. Хвала Аллаху, Который оживил нас после того, как умертвил, и к Нему возвращение.",
                  source: "аль-Бухари"),
        DailyCard(id: "m2",
                  period: .morning,
                  headline: "О постоянстве",
                  text: "Лучшие из дел — те, что совершаются постоянно, даже если они малы.",
                  source: "аль-Бухари, Муслим"),
        DailyCard(id: "m3",
                  period: .morning,
                  headline: "О силе",
                  text: "Сильный верующий лучше и любимее Аллаху, чем слабый, и в каждом из них есть благо.",
                  source: "Муслим"),
        DailyCard(id: "m4",
                  period: .morning,
                  headline: "О теле",
                  text: "Поистине, в теле есть кусочек плоти: если он праведен, то и всё тело праведно, а если испорчен — то и всё тело.",
                  source: "аль-Бухари"),
        DailyCard(id: "m5",
                  period: .morning,
                  headline: "О дне",
                  text: "Дисциплина — это выбор между тем, чего хочешь сейчас, и тем, чего хочешь больше всего.",
                  source: "цитата")
    ]

    static let night: [DailyCard] = [
        DailyCard(id: "n1",
                  period: .night,
                  headline: "Перед сном",
                  text: "Бисмика-Ллахумма амуту ва ахья. С Твоим именем, о Аллах, я умираю и оживаю.",
                  source: "аль-Бухари"),
        DailyCard(id: "n2",
                  period: .night,
                  headline: "Аят аль-Курси",
                  text: "Читается перед сном: «Аллах — нет божества, кроме Него, Живого, Вседержителя…»",
                  source: "аль-Бухари"),
        DailyCard(id: "n3",
                  period: .night,
                  headline: "О ночи",
                  text: "Он — Тот, Кто сделал для вас ночь покровом, а сон — отдыхом.",
                  source: "Коран, 25:47"),
        DailyCard(id: "n4",
                  period: .night,
                  headline: "О прощении",
                  text: "И спешите к прощению от вашего Господа и к Раю, ширина которого — небеса и земля.",
                  source: "Коран, 3:133"),
        DailyCard(id: "n5",
                  period: .night,
                  headline: "Об итоге дня",
                  text: "Не важно, сколько ты сделал сегодня. Важно, что завтра ты продолжишь.",
                  source: "цитата")
    ]

    /// Ротация по дню года: одна и та же карточка не возвращается каждый день.
    static func card(for period: CardPeriod, date: Date = Date(), calendar: Calendar = .current) -> DailyCard {
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let pool = period == .morning ? morning : night
        guard !pool.isEmpty else {
            return DailyCard(id: "empty", period: period, headline: "", text: "", source: "")
        }
        return pool[(dayOfYear - 1) % pool.count]
    }
}

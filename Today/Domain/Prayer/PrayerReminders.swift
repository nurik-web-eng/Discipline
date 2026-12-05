import Foundation
import UserNotifications

struct PlannedPrayerNotification: Sendable, Identifiable {
    let id: String
    let title: String
    let body: String
    let fireDate: Date
}

/// Скользящее окно: iOS держит максимум 64 отложенных уведомления.
struct PrayerReminderPlanner {

    var horizonDays: Int
    var maximumRequests: Int

    init(horizonDays: Int = 3, maximumRequests: Int = 40) {
        self.horizonDays = horizonDays
        self.maximumRequests = maximumRequests
    }

    func plan(settings: PrayerSettings,
              now: Date = Date(),
              calendar: Calendar = .current) -> [PlannedPrayerNotification] {
        let calculator = PrayerTimesCalculator(settings: settings)
        let days = calculator.days(from: now, count: horizonDays, calendar: calendar)

        var planned: [PlannedPrayerNotification] = []

        for day in days {
            for item in day.prayerTimes() {
                let isFriday = calendar.component(.weekday, from: item.date) == 6
                let stamp = Int(item.date.timeIntervalSince1970)

                if settings.reminderMinutesBefore > 0,
                   let early = calendar.date(byAdding: .minute, value: -settings.reminderMinutesBefore, to: item.date),
                   early > now {
                    planned.append(
                        PlannedPrayerNotification(
                            id: "pray.reminder.\(item.prayer.rawValue).\(stamp)",
                            title: "\(item.prayer.title) через \(settings.reminderMinutesBefore) мин",
                            body: isFriday && item.prayer == .dhuhr ? "Пятничная молитва — джума" : "Скоро время намаза",
                            fireDate: early
                        )
                    )
                }

                guard settings.remindAtPrayerTime, item.date > now else { continue }

                var title = item.prayer.title
                var body = "Время намаза"

                if isFriday && item.prayer == .dhuhr && settings.jumuahReminder {
                    title = "Джума"
                    body = "Пятничная молитва"
                }

                if item.prayer == .fajr && settings.fajrSpecialAdhan {
                    body = "Ас-саляту хайрун мина-н-наум — молитва лучше сна"
                }

                planned.append(
                    PlannedPrayerNotification(
                        id: "pray.adhan.\(item.prayer.rawValue).\(stamp)",
                        title: title,
                        body: body,
                        fireDate: item.date
                    )
                )
            }
        }

        let sorted = planned.sorted { $0.fireDate < $1.fireDate }
        return Array(sorted.prefix(maximumRequests))
    }
}

actor PrayerReminderScheduler {
    static let shared = PrayerReminderScheduler()

    private let center: UNUserNotificationCenter
    private let prefix = "pray."

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func requestAuthorization() async -> Bool {
        let options: UNAuthorizationOptions = [.alert, .sound, .badge]
        return (try? await center.requestAuthorization(options: options)) ?? false
    }

    func apply(plan: [PlannedPrayerNotification]) async throws {
        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !stale.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: stale)
        }

        for item in plan {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: item.fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try await center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
        }
    }
}

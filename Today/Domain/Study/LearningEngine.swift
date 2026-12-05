import Foundation
import UserNotifications

enum LearningEngine {

    /// Начало недели (понедельник).
    static func weekStart(for date: Date, calendar: Calendar = .current) -> Date {
        var calendar = calendar
        calendar.firstWeekday = 2
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    static func topics(for track: LearningTrack,
                       topics: [DailyTopic],
                       date: Date = Date(),
                       calendar: Calendar = .current) -> [DailyTopic] {
        topics.filter { $0.trackID == track.id && calendar.isDate($0.date, inSameDayAs: date) }
    }

    static func goals(for track: LearningTrack,
                      goals: [WeeklyGoal],
                      date: Date = Date(),
                      calendar: Calendar = .current) -> [WeeklyGoal] {
        let start = weekStart(for: date, calendar: calendar)
        return goals.filter { $0.trackID == track.id && calendar.isDate($0.weekStart, inSameDayAs: start) }
    }

    /// Текст вечернего уведомления «что завтра».
    static func tomorrowDigest(slots: [ScheduleSlot],
                               homework: [Homework],
                               subjects: [Subject],
                               date: Date = Date(),
                               calendar: Calendar = .current) -> String {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: date) else { return "" }
        let weekday = WeekdayNames.number(for: tomorrow, calendar: calendar)
        let lessons = slots.filter { $0.weekday == weekday }.sorted { $0.startMinutes < $1.startMinutes }
        let pending = homework.filter { !$0.isDone }

        var parts: [String] = []

        if lessons.isEmpty {
            parts.append("Завтра уроков нет")
        } else {
            let names = lessons.compactMap { slot -> String? in
                guard let id = slot.subjectID,
                      let subject = subjects.first(where: { $0.id == id }) else { return nil }
                return subject.name
            }
            let list = names.isEmpty ? "" : ": " + names.prefix(4).joined(separator: ", ")
            parts.append("Завтра \(lessons.count) уроков\(list)")
        }

        if pending.isEmpty {
            parts.append("домашка сделана")
        } else {
            parts.append("не сделано ДЗ: \(pending.count)")
        }

        return parts.joined(separator: ", ") + "."
    }
}

// MARK: - Вечернее уведомление

struct PlannedStudyNotification: Sendable, Identifiable {
    let id: String
    let title: String
    let body: String
    let fireDate: Date
}

struct StudyDigestPlanner {

    var daysAhead: Int
    var hour: Int

    init(daysAhead: Int = 3, hour: Int = 20) {
        self.daysAhead = daysAhead
        self.hour = hour
    }

    func plan(slots: [ScheduleSlot],
              homework: [Homework],
              subjects: [Subject],
              now: Date = Date(),
              calendar: Calendar = .current) -> [PlannedStudyNotification] {
        var planned: [PlannedStudyNotification] = []
        let today = calendar.startOfDay(for: now)

        for offset in 0..<daysAhead {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fireDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  fireDate > now else { continue }

            let body = LearningEngine.tomorrowDigest(slots: slots,
                                                     homework: homework,
                                                     subjects: subjects,
                                                     date: day,
                                                     calendar: calendar)
            guard !body.isEmpty else { continue }

            planned.append(
                PlannedStudyNotification(
                    id: "study.digest.\(Int(day.timeIntervalSince1970))",
                    title: "Завтра",
                    body: body,
                    fireDate: fireDate
                )
            )
        }

        return planned
    }
}

actor StudyNotificationScheduler {
    static let shared = StudyNotificationScheduler()

    private let center: UNUserNotificationCenter
    private let prefix = "study."

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func apply(plan: [PlannedStudyNotification]) async throws {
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

            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute],
                                                            from: item.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try await center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
        }
    }
}

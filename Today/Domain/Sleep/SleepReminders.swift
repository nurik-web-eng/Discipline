import Foundation
import UserNotifications

enum SleepReminderScheduler {
    static let bedtimeID = "sleep.bedtime"
    static let morningID = "sleep.morning"

    static func reschedule(settings: SleepSettings) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [bedtimeID, morningID])

        let status = await center.notificationSettings()
        switch status.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            break
        default:
            return
        }

        var bedtimeMinutes = settings.bedtimeHour * 60 + settings.bedtimeMinute - settings.reminderMinutesBefore
        while bedtimeMinutes < 0 { bedtimeMinutes += 24 * 60 }

        var bedtimeComponents = DateComponents()
        bedtimeComponents.hour = bedtimeMinutes / 60
        bedtimeComponents.minute = bedtimeMinutes % 60

        let bedtimeContent = UNMutableNotificationContent()
        bedtimeContent.title = "Скоро спать"
        bedtimeContent.body = "Отбой в \(settings.bedtimeLabel). Телефон — на зарядку, экран — в сторону."
        bedtimeContent.sound = .default

        let bedtimeTrigger = UNCalendarNotificationTrigger(dateMatching: bedtimeComponents, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: bedtimeID,
                                                    content: bedtimeContent,
                                                    trigger: bedtimeTrigger))

        var morningComponents = DateComponents()
        morningComponents.hour = settings.wakeHour
        morningComponents.minute = settings.wakeMinute

        let morningContent = UNMutableNotificationContent()
        morningContent.title = "Подъём"
        morningContent.body = "Открой карточку утра."
        morningContent.sound = .default

        let morningTrigger = UNCalendarNotificationTrigger(dateMatching: morningComponents, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: morningID,
                                                    content: morningContent,
                                                    trigger: morningTrigger))
    }

    static func cancelAll() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [bedtimeID, morningID])
    }
}

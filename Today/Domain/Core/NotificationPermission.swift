import Foundation
import UserNotifications

enum NotificationPermission {
    @discardableResult
    static func request() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let options: UNAuthorizationOptions = [.alert, .sound, .badge]
        return (try? await center.requestAuthorization(options: options)) ?? false
    }
}

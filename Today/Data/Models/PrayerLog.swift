import Foundation
import SwiftData

@Model
final class PrayerLog {
    var date: Date
    var prayerRaw: String
    var statusRaw: String
    var note: String?

    init(date: Date = Date(), prayer: Prayer, status: PrayerStatus = .done, note: String? = nil) {
        self.date = date
        self.prayerRaw = prayer.rawValue
        self.statusRaw = status.rawValue
        self.note = note
    }

    var prayer: Prayer {
        get { Prayer(rawValue: prayerRaw) ?? .fajr }
        set { prayerRaw = newValue.rawValue }
    }

    var status: PrayerStatus {
        get { PrayerStatus(rawValue: statusRaw) ?? .notMarked }
        set { statusRaw = newValue.rawValue }
    }
}

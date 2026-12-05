import Foundation
import SwiftData

@Model
final class SleepLog {
    var date: Date
    var bedtime: Date?
    var wakeTime: Date?

    init(date: Date = Date(), bedtime: Date? = nil, wakeTime: Date? = nil) {
        self.date = date
        self.bedtime = bedtime
        self.wakeTime = wakeTime
    }
}

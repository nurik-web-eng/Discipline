import Foundation
import SwiftData

struct GoalCheck: Codable, Identifiable, Equatable {
    var id: UUID
    var text: String
    var isAchieved: Bool

    init(id: UUID = UUID(), text: String, isAchieved: Bool = false) {
        self.id = id
        self.text = text
        self.isAchieved = isAchieved
    }
}

@Model
final class Reflection {
    var id: UUID
    var date: Date
    /// day / week
    var periodRaw: String
    var checksJSON: String
    var note: String

    init(date: Date = Date(), period: String = "day", checks: [GoalCheck] = [], note: String = "") {
        self.id = UUID()
        self.date = date
        self.periodRaw = period
        self.checksJSON = Reflection.encode(checks)
        self.note = note
    }

    var checks: [GoalCheck] {
        guard let data = checksJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([GoalCheck].self, from: data) else {
            return []
        }
        return decoded
    }

    func setChecks(_ checks: [GoalCheck]) {
        checksJSON = Reflection.encode(checks)
    }

    static func encode(_ checks: [GoalCheck]) -> String {
        guard let data = try? JSONEncoder().encode(checks),
              let string = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return string
    }
}

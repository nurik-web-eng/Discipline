import Foundation
import SwiftData

// MARK: - Перечисления

enum TrackKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case school
    case selfStudy
    case language
    case project

    var id: String { rawValue }

    var title: String {
        switch self {
        case .school: return "Школа"
        case .selfStudy: return "Самообразование"
        case .language: return "Язык"
        case .project: return "Проект"
        }
    }
}

// MARK: - Предмет

@Model
final class Subject {
    var id: UUID
    var name: String
    var teacher: String
    var colorHex: String
    /// Веса типов работ в JSON: {"контрольная": 2, "домашняя": 1}.
    var gradeWeightsJSON: String

    init(name: String, teacher: String = "", colorHex: String = "#B89AF0", gradeWeights: [String: Double] = [:]) {
        self.id = UUID()
        self.name = name
        self.teacher = teacher
        self.colorHex = colorHex
        self.gradeWeightsJSON = Subject.encode(gradeWeights)
    }

    var gradeWeights: [String: Double] {
        guard let data = gradeWeightsJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: Double].self, from: data) else {
            return [:]
        }
        return decoded
    }

    static func encode(_ weights: [String: Double]) -> String {
        guard let data = try? JSONEncoder().encode(weights),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }
}

// MARK: - Оценка

@Model
final class Grade {
    var id: UUID
    var subjectID: UUID
    var date: Date
    /// 1…5
    var value: Int
    var workType: String
    var weight: Double

    init(subjectID: UUID, date: Date = Date(), value: Int, workType: String = "домашняя", weight: Double = 1) {
        self.id = UUID()
        self.subjectID = subjectID
        self.date = date
        self.value = value
        self.workType = workType
        self.weight = weight
    }
}

// MARK: - Домашка

@Model
final class Homework {
    var id: UUID
    var subjectID: UUID
    var text: String
    var dueDate: Date
    var isDone: Bool

    init(subjectID: UUID, text: String, dueDate: Date = Date(), isDone: Bool = false) {
        self.id = UUID()
        self.subjectID = subjectID
        self.text = text
        self.dueDate = dueDate
        self.isDone = isDone
    }
}

// MARK: - Урок в расписании

@Model
final class ScheduleSlot {
    var id: UUID
    /// 1 — понедельник … 7 — воскресенье.
    var weekday: Int
    var startMinutes: Int
    var endMinutes: Int
    var subjectID: UUID?
    var place: String
    var reminderMinutesBefore: Int

    init(weekday: Int,
         startMinutes: Int,
         endMinutes: Int,
         subjectID: UUID? = nil,
         place: String = "",
         reminderMinutesBefore: Int = 10) {
        self.id = UUID()
        self.weekday = weekday
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
        self.subjectID = subjectID
        self.place = place
        self.reminderMinutesBefore = reminderMinutesBefore
    }

    var startLabel: String {
        String(format: "%02d:%02d", startMinutes / 60, startMinutes % 60)
    }
}

// MARK: - Учебный трек

@Model
final class LearningTrack {
    var id: UUID
    var name: String
    var kindRaw: String
    var place: String
    /// Расписание строкой "1:540,3:600" — день недели и минуты от полуночи.
    var scheduleRaw: String

    init(name: String, kind: TrackKind = .selfStudy, place: String = "", scheduleRaw: String = "") {
        self.id = UUID()
        self.name = name
        self.kindRaw = kind.rawValue
        self.place = place
        self.scheduleRaw = scheduleRaw
    }

    var kind: TrackKind {
        get { TrackKind(rawValue: kindRaw) ?? .selfStudy }
        set { kindRaw = newValue.rawValue }
    }

    var scheduleSlots: [(weekday: Int, minutes: Int)] {
        scheduleRaw.split(separator: ",").compactMap { piece in
            let parts = piece.split(separator: ":")
            guard parts.count == 2,
                  let day = Int(parts[0]),
                  let minutes = Int(parts[1]) else { return nil }
            return (day, minutes)
        }
    }

    var scheduleLabel: String {
        let slots = scheduleSlots
        guard !slots.isEmpty else { return "без расписания" }
        return slots
            .map { "\(WeekdayNames.short($0.weekday)) \(String(format: "%02d:%02d", $0.minutes / 60, $0.minutes % 60))" }
            .joined(separator: ", ")
    }
}

// MARK: - Тема дня

@Model
final class DailyTopic {
    var id: UUID
    var trackID: UUID
    var date: Date
    var topic: String

    init(trackID: UUID, date: Date = Date(), topic: String) {
        self.id = UUID()
        self.trackID = trackID
        self.date = date
        self.topic = topic
    }
}

// MARK: - Цель недели

@Model
final class WeeklyGoal {
    var id: UUID
    var trackID: UUID
    var weekStart: Date
    var text: String
    var isAchieved: Bool
    var note: String

    init(trackID: UUID, weekStart: Date, text: String, isAchieved: Bool = false, note: String = "") {
        self.id = UUID()
        self.trackID = trackID
        self.weekStart = weekStart
        self.text = text
        self.isAchieved = isAchieved
        self.note = note
    }
}

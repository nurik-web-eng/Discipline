import Foundation

enum GradeCalculator {

    /// Средневзвешенная оценка. Вес каждой работы учитывается отдельно.
    static func weightedAverage(_ grades: [Grade]) -> Double {
        guard !grades.isEmpty else { return 0 }
        var totalWeight = 0.0
        var total = 0.0
        for grade in grades {
            let weight = max(0.1, grade.weight)
            totalWeight += weight
            total += Double(grade.value) * weight
        }
        guard totalWeight > 0 else { return 0 }
        return total / totalWeight
    }

    /// Оценка за четверть: округление в пользу ученика (4.5 → 5).
    static func termGrade(_ grades: [Grade]) -> Int {
        guard !grades.isEmpty else { return 0 }
        let average = weightedAverage(grades)
        let rounded = Int(average.rounded(.toNearestOrAwayFromZero))
        return min(5, max(1, rounded))
    }

    /// Вес работы по типу из настроек предмета.
    static func weight(for workType: String, subject: Subject?) -> Double {
        guard let subject else { return 1 }
        return subject.gradeWeights[workType] ?? 1
    }
}

import SwiftData

/// Единый список моделей для хранилища. Один список на приложение и превью —
/// чтобы не забыть добавить модель в трёх местах.
enum AppModels {
    static let all: [any PersistentModel.Type] = [
        Profile.self,
        Product.self,
        MealLog.self,
        NutritionGoal.self,
        WaterLog.self,
        WeightLog.self,
        PrayerLog.self,
        Ritual.self,
        Exercise.self,
        WorkoutSchedule.self,
        WorkoutLog.self,
        SleepLog.self,
        Subject.self,
        Grade.self,
        Homework.self,
        ScheduleSlot.self,
        LearningTrack.self,
        DailyTopic.self,
        WeeklyGoal.self,
        Reflection.self
    ]
}

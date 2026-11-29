import SwiftUI
import SwiftData

@main
struct GymRankApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            UserProfile.self,
            Exercise.self,
            WorkoutSet.self,
            Routine.self,
            RoutineItem.self,
            TrainingSession.self,
            SerieSessao.self
        ])
    }
}

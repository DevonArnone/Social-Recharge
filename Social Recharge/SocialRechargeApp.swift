import SwiftUI
import SwiftData

@main
struct SocialRechargeApp: App {
    @State private var prefs = AppPreferences.shared

    var body: some Scene {
        WindowGroup {
            if prefs.hasCompletedOnboarding {
                ContentView()
            } else {
                OnboardingFlow()
                    .onChange(of: prefs.hasCompletedOnboarding) { _, completed in
                        if completed { }
                    }
            }
        }
        .modelContainer(for: [Friend.self, Interaction.self])
    }
}

//
//  SocialRechargeApp.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/1/26.
//

import SwiftUI
import SwiftData
import UserNotifications

@main
struct SocialRechargeApp: App {
    @State private var prefs = AppPreferences.shared

    init() {
        Self.clearLegacyReminderState()
    }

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

    private static func clearLegacyReminderState() {
        let defaults = UserDefaults.standard

        defaults.removeObject(forKey: "notificationDigestEnabled")
        defaults.removeObject(forKey: "digestHour")
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["daily-digest"])
    }
}

//
//  AppPreferences.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/14/26.
//


import Foundation

@Observable
class AppPreferences {
    static let shared = AppPreferences()

    var hasCompletedOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") }
        set { UserDefaults.standard.set(newValue, forKey: "hasCompletedOnboarding") }
    }

    var weeklyInteractionGoal: Int {
        get {
            let val = UserDefaults.standard.integer(forKey: "weeklyInteractionGoal")
            return val == 0 ? 5 : val
        }
        set { UserDefaults.standard.set(newValue, forKey: "weeklyInteractionGoal") }
    }

    var demoModeActive: Bool {
        get { UserDefaults.standard.bool(forKey: "demoModeActive") }
        set { UserDefaults.standard.set(newValue, forKey: "demoModeActive") }
    }

    private init() {}
}

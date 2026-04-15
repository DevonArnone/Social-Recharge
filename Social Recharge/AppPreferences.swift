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

    var notificationDigestEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "notificationDigestEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "notificationDigestEnabled") }
    }

    var digestHour: Int {
        get {
            let val = UserDefaults.standard.integer(forKey: "digestHour")
            return val == 0 ? 9 : val
        }
        set { UserDefaults.standard.set(newValue, forKey: "digestHour") }
    }

    private init() {}
}

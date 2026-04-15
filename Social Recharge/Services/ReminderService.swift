import Foundation
import UserNotifications
import SwiftData

struct ReminderService {
    static func scheduleDigest(friends: [Friend]) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }

        let urgentFriends = friends
            .filter { $0.urgencyTier != .good }
            .sorted { $0.urgencyScore > $1.urgencyScore }

        guard !urgentFriends.isEmpty else {
            await center.removePendingNotificationRequests(withIdentifiers: ["daily-digest"])
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Time to check in 👋"
        content.sound = .default

        let names = urgentFriends.prefix(2).map(\.name)
        let extra = urgentFriends.count > 2 ? " and \(urgentFriends.count - 2) other\(urgentFriends.count - 2 == 1 ? "" : "s")" : ""
        content.body = "Reach out to \(names.joined(separator: ", "))\(extra)"

        let hour = AppPreferences.shared.digestHour
        var components = DateComponents()
        components.hour = hour
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily-digest", content: content, trigger: trigger)

        try? await center.add(request)
    }

    static func cancelDigest() async {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["daily-digest"])
    }
}

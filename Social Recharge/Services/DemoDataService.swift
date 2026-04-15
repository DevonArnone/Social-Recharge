import Foundation
import SwiftData

struct DemoDataService {
    static func seed(in context: ModelContext) async {
        let meta: [(name: String, rel: String, closeness: ClosenessLevel, city: String, countryCode: String, daysAgo: Int?, type: InteractionType)] = [
            ("Alex Chen",      "Friend",    .close,   "New York",       "US", 3,   .hangout),
            ("Maya Johnson",   "Family",    .close,   "Chicago",        "US", 10,  .call),
            ("Jordan Lee",     "Friend",    .regular, "Los Angeles",    "US", 5,   .text),
            ("Sam Torres",     "Colleague", .regular, "Austin",         "US", 20,  .facetime),
            ("Riley Park",     "Friend",    .regular, "Seattle",        "US", 30,  .text),
            ("Casey Williams", "Colleague", .casual,  "Boston",         "US", 8,   .call),
            ("Elena Rossi",    "Friend",    .regular, "Rome",           "IT", 15,  .text),
            ("Liam Nguyen",    "Friend",    .casual,  "Toronto",        "CA", 25,  .hangout),
            ("Sofia Patel",    "Family",    .close,   "London",         "GB", 40,  .call),
            ("Marco Díaz",     "Friend",    .casual,  "Mexico City",    "MX", nil, .text),
        ]

        for item in meta {
            let friend = Friend(
                name: item.name,
                relationshipType: item.rel,
                closeness: item.closeness,
                city: item.city,
                countryCode: item.countryCode
            )
            context.insert(friend)

            if let daysAgo = item.daysAgo {
                let interaction = Interaction(
                    type: item.type,
                    date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
                )
                context.insert(interaction)
                friend.interactions.append(interaction)
            }
        }

        AppPreferences.shared.demoModeActive = true
    }

    static func reset(in context: ModelContext) throws {
        try context.delete(model: Friend.self)
        try context.delete(model: Interaction.self)
        AppPreferences.shared.demoModeActive = false
    }
}

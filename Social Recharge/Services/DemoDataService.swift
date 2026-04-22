//
//  DemoDataService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/16/26.
//

import Foundation
import SwiftData

struct DemoDataService {
    static func seed(in context: ModelContext) async {
        let cal = Calendar.current
        typealias Meta = (name: String, rel: String, closeness: ClosenessLevel, city: String, countryCode: String, daysAgo: Int?, type: InteractionType, birthday: Date?)
        let meta: [Meta] = [
            ("Alex Chen",      "Friend",    .close,   "New York",       "US", 3,   .hangout, cal.date(from: DateComponents(year: 1993, month: 4, day: 22))),
            ("Maya Johnson",   "Family",    .close,   "Chicago",        "US", 10,  .call,    cal.date(from: DateComponents(year: 1991, month: 4, day: 20))),
            ("Jordan Lee",     "Friend",    .regular, "Los Angeles",    "US", 5,   .text,    nil),
            ("Sam Torres",     "Colleague", .regular, "Austin",         "US", 20,  .facetime, nil),
            ("Riley Park",     "Friend",    .regular, "Seattle",        "US", 30,  .text,    nil),
            ("Casey Williams", "Colleague", .casual,  "Boston",         "US", 8,   .call,    nil),
            ("Elena Rossi",    "Friend",    .regular, "Rome",           "IT", 15,  .text,    nil),
            ("Liam Nguyen",    "Friend",    .casual,  "Toronto",        "CA", 25,  .hangout, nil),
            ("Sofia Patel",    "Family",    .close,   "London",         "GB", 40,  .call,    nil),
            ("Marco Díaz",     "Friend",    .casual,  "Mexico City",    "MX", nil, .text,    nil),
        ]

        for item in meta {
            let friend = Friend(
                name: item.name,
                relationshipType: item.rel,
                closeness: item.closeness,
                city: item.city,
                countryCode: item.countryCode,
                birthday: item.birthday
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

//
//  Person.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//


import Foundation
import SwiftData
import SwiftUI

enum ClosenessLevel: String, Codable, CaseIterable {
    case close = "Close"
    case regular = "Regular"
    case casual = "Casual"

    var dayThreshold: Int {
        switch self {
        case .close:   return 7
        case .regular: return 14
        case .casual:  return 30
        }
    }
}

enum UrgencyTier {
    case good, checkIn, overdue

    var color: Color {
        switch self {
        case .good:    return .green
        case .checkIn: return Color.orange
        case .overdue: return .red
        }
    }

    var label: String {
        switch self {
        case .good:    return "Doing well"
        case .checkIn: return "Check in soon"
        case .overdue: return "Overdue"
        }
    }

    var icon: String {
        switch self {
        case .good:    return "checkmark.circle.fill"
        case .checkIn: return "clock.fill"
        case .overdue: return "exclamationmark.circle.fill"
        }
    }
}

@Model
class Friend {
    var id: UUID
    var name: String
    var relationshipType: String
    var closeness: ClosenessLevel
    var city: String
    var countryCode: String
    var notes: String
    var photoData: Data?
    var photoURL: String?
    var lastContactOverride: Date?
    var birthday: Date?
    var createdAt: Date
    @Relationship(deleteRule: .cascade) var interactions: [Interaction]

    init(
        name: String,
        relationshipType: String = "Friend",
        closeness: ClosenessLevel = .regular,
        city: String = "",
        countryCode: String = "",
        notes: String = "",
        photoData: Data? = nil,
        photoURL: String? = nil,
        lastContactOverride: Date? = nil,
        birthday: Date? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.relationshipType = relationshipType
        self.closeness = closeness
        self.city = city
        self.countryCode = countryCode
        self.notes = notes
        self.photoData = photoData
        self.photoURL = photoURL
        self.lastContactOverride = lastContactOverride
        self.birthday = birthday
        self.createdAt = Date()
        self.interactions = []
    }

    var lastContactDate: Date {
        interactions.map(\.date).max() ?? lastContactOverride ?? createdAt
    }

    var daysSinceContact: Int {
        Calendar.current.dateComponents([.day], from: lastContactDate, to: .now).day ?? 0
    }

    var urgencyScore: Double {
        Double(daysSinceContact) / Double(closeness.dayThreshold)
    }

    var urgencyTier: UrgencyTier {
        if urgencyScore < 0.75 { return .good }
        if urgencyScore < 1.0  { return .checkIn }
        return .overdue
    }

    var lastContactLabel: String {
        let days = daysSinceContact
        if days == 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        return "\(days) days ago"
    }

    var flagEmoji: String {
        guard countryCode.count == 2 else { return "" }
        let base: UInt32 = 127397
        return countryCode.uppercased().unicodeScalars.compactMap {
            Unicode.Scalar(base + $0.value).map(String.init)
        }.joined()
    }

    var daysUntilBirthday: Int? {
        guard let bday = birthday else { return nil }
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        var comps = cal.dateComponents([.month, .day], from: bday)
        comps.year = cal.component(.year, from: today)
        var next = cal.date(from: comps) ?? today
        if next < today {
            comps.year = (comps.year ?? 0) + 1
            next = cal.date(from: comps) ?? today
        }
        return cal.dateComponents([.day], from: today, to: next).day
    }

    var healthScore: Int {
        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -30, to: .now)!

        // How current is the relationship? (0–50 pts)
        let urgencyComponent = max(0.0, 1.0 - min(urgencyScore, 1.5)) * 50.0

        // Interaction frequency vs expected rate for this closeness level (0–30 pts)
        let recentCount = Double(interactions.filter { $0.date >= cutoff }.count)
        let expectedPerMonth = 30.0 / Double(closeness.dayThreshold)
        let freqComponent = min(1.0, recentCount / max(1.0, expectedPerMonth)) * 30.0

        // Has this relationship been maintained at all? (0–20 pts)
        let consistencyComponent: Double = interactions.isEmpty ? 0.0 : 20.0

        return min(100, max(0, Int((urgencyComponent + freqComponent + consistencyComponent).rounded())))
    }
}

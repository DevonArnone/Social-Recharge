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
    case good = "Good"
    case casual = "Casual"

    var decayDays: Double {
        switch self {
        case .close: return 7
        case .good: return 14
        case .casual: return 30
        }
    }
}

enum UrgencyTier {
    case good, checkIn, overdue

    var color: Color {
        switch self {
        case .good: return .green
        case .checkIn: return .orange
        case .overdue: return .red
        }
    }

    var label: String {
        switch self {
        case .good: return "Doing well"
        case .checkIn: return "Check in soon"
        case .overdue: return "Overdue"
        }
    }

    var icon: String {
        switch self {
        case .good: return "checkmark.circle.fill"
        case .checkIn: return "clock.fill"
        case .overdue: return "exclamationmark.circle.fill"
        }
    }
}

@Model
class Friend {
    var id: UUID
    var name: String
    var photoURL: String?
    var city: String?
    var country: String?
    var closeness: ClosenessLevel
    var createdAt: Date
    @Relationship(deleteRule: .cascade) var interactions: [Interaction]

    init(name: String, closeness: ClosenessLevel = .good, photoURL: String? = nil, city: String? = nil, country: String? = nil) {
        self.id = UUID()
        self.name = name
        self.closeness = closeness
        self.photoURL = photoURL
        self.city = city
        self.country = country
        self.createdAt = Date()
        self.interactions = []
    }

    var lastInteractionDate: Date? {
        interactions.max(by: { $0.date < $1.date })?.date
    }

    var daysSinceContact: Int {
        guard let last = lastInteractionDate else { return 999 }
        return Calendar.current.dateComponents([.day], from: last, to: .now).day ?? 0
    }

    var urgencyScore: Double {
        let days = Double(daysSinceContact)
        let threshold = closeness.decayDays
        return days / threshold
    }

    var urgencyTier: UrgencyTier {
        switch urgencyScore {
        case ..<0.5: return .good
        case 0.5..<1.0: return .checkIn
        default: return .overdue
        }
    }

    var lastContactLabel: String {
        let days = daysSinceContact
        if days >= 999 { return "Never contacted" }
        if days == 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        return "\(days) days ago"
    }
}

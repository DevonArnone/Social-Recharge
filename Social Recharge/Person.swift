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
        lastContactOverride: Date? = nil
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
}

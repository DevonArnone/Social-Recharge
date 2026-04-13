//
//  Interaction.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/3/26.
//

import Foundation
import SwiftData

enum InteractionType: String, Codable, CaseIterable {
    case text = "Text"
    case call = "Call"
    case hangout = "Hung out"
    case facetime = "FaceTime"

    var icon: String {
        switch self {
        case .text: return "message.fill"
        case .call: return "phone.fill"
        case .hangout: return "person.2.fill"
        case .facetime: return "video.fill"
        }
    }
}

@Model
class Interaction {
    var id: UUID
    var type: InteractionType
    var date: Date
    var note: String
    var friend: Friend?

    init(type: InteractionType, date: Date = .now, note: String = "") {
        self.id = UUID()
        self.type = type
        self.date = date
        self.note = note
    }
}

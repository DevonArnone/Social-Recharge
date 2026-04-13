//
//  SocialRechargeApp.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/1/26.
//

import SwiftUI
import SwiftData

@main
struct SocialRechargeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Friend.self, Interaction.self])
    }
}

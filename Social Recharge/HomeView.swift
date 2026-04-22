//
//  HomeView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/1/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "house.fill") }
            FriendsListView()
                .tabItem { Label("Friends", systemImage: "person.2.fill") }
            FriendMapView()
                .tabItem { Label("Map", systemImage: "map.fill") }
            SocialHealthView()
                .tabItem { Label("Insights", systemImage: "chart.bar.fill") }
        }
        .tint(.orange)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Friend.self, Interaction.self], inMemory: true)
}

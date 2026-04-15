import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var friends: [Friend]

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
        .task { await ReminderService.scheduleDigest(friends: friends) }
        .onChange(of: friends.count) {
            Task { await ReminderService.scheduleDigest(friends: friends) }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Friend.self, Interaction.self], inMemory: true)
}

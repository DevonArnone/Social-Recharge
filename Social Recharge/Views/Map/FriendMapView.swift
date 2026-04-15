import SwiftUI
import SwiftData
import MapKit
import CoreLocation

struct FriendMapView: View {
    @Query private var friends: [Friend]

    @State private var geocoded: [UUID: CLLocationCoordinate2D] = [:]
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedFriend: Friend?
    @State private var isGeocoding = false

    private var annotatedFriends: [(friend: Friend, coordinate: CLLocationCoordinate2D)] {
        friends.compactMap { friend in
            guard let coord = geocoded[friend.id] else { return nil }
            return (friend: friend, coordinate: coord)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Map(position: $cameraPosition) {
                    ForEach(annotatedFriends, id: \.friend.id) { item in
                        Annotation(item.friend.name, coordinate: item.coordinate, anchor: .bottom) {
                            FriendMapPin(friend: item.friend)
                                .onTapGesture { selectedFriend = item.friend }
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .ignoresSafeArea(edges: .bottom)

                if isGeocoding && geocoded.isEmpty {
                    ProgressView("Locating friends...")
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding(.top, 8)
                }
            }
            .overlay(alignment: .bottom) {
                legendOverlay
                    .padding(.bottom, 32)
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $selectedFriend) { friend in
                NavigationStack {
                    FriendDetailView(friend: friend)
                }
                .presentationDetents([.medium, .large])
            }
            .task { await geocodeFriends() }
            .onChange(of: friends.count) {
                Task { await geocodeFriends() }
            }
        }
    }

    private var legendOverlay: some View {
        HStack(spacing: 10) {
            legendPill(color: UrgencyTier.good.color,    label: "Good")
            legendPill(color: UrgencyTier.checkIn.color, label: "Check in")
            legendPill(color: UrgencyTier.overdue.color, label: "Overdue")
        }
    }

    private func legendPill(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption2).fontWeight(.medium)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private func geocodeFriends() async {
        isGeocoding = true
        for friend in friends {
            guard geocoded[friend.id] == nil, !friend.city.isEmpty else { continue }
            if let coord = try? await GeocodingService.shared.coordinate(for: friend.city) {
                geocoded[friend.id] = coord
            }
        }
        isGeocoding = false
    }
}

struct FriendMapPin: View {
    let friend: Friend

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(friend.urgencyTier.color)
                    .frame(width: 48, height: 48)
                    .shadow(color: friend.urgencyTier.color.opacity(0.45), radius: 5, y: 2)
                AvatarView(friend: friend, size: 40)
            }
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 12))
                .foregroundStyle(friend.urgencyTier.color)
                .offset(y: -3)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let sampleData: [(String, ClosenessLevel, String, String)] = [
        ("Alex Chen",    .close,   "New York",      "US"),
        ("Maya Johnson", .close,   "San Francisco", "US"),
        ("Jordan Lee",   .regular, "London",        "GB"),
        ("Sam Torres",   .casual,  "Mexico City",   "MX"),
    ]
    for (name, closeness, city, code) in sampleData {
        let friend = Friend(name: name, closeness: closeness, city: city, countryCode: code)
        container.mainContext.insert(friend)
    }

    return FriendMapView()
        .modelContainer(container)
}

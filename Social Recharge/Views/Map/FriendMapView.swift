//
//  FriendMapView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/12/26.
//

import SwiftUI
import SwiftData
import MapKit
import CoreLocation

enum MapFilter: String, CaseIterable {
    case all = "All"
    case needsAttention = "Needs Attention"
    case overdueOnly = "Overdue"
}

struct FriendMapView: View {
    @Query private var friends: [Friend]

    @State private var geocoded: [UUID: CLLocationCoordinate2D] = [:]
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedFriend: Friend?
    @State private var isGeocoding = false
    @State private var mapFilter: MapFilter = .all

    private var friendsWithCities: [Friend] { friends.filter { !$0.city.isEmpty } }

    private var annotatedFriends: [(friend: Friend, coordinate: CLLocationCoordinate2D)] {
        friends.compactMap { friend in
            guard let coord = geocoded[friend.id] else { return nil }
            return (friend: friend, coordinate: coord)
        }
    }

    private var filteredAnnotatedFriends: [(friend: Friend, coordinate: CLLocationCoordinate2D)] {
        annotatedFriends.filter { item in
            switch mapFilter {
            case .all:            return true
            case .needsAttention: return item.friend.urgencyTier != .good
            case .overdueOnly:    return item.friend.urgencyTier == .overdue
            }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if friendsWithCities.isEmpty {
                    ContentUnavailableView(
                        "No Locations Set",
                        systemImage: "map",
                        description: Text("Add a city to your friends' profiles to see them on the map.")
                    )
                } else {
                    mapContent
                }
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var mapContent: some View {
        ZStack(alignment: .top) {
            Map(position: $cameraPosition) {
                ForEach(filteredAnnotatedFriends, id: \.friend.id) { item in
                    Annotation(item.friend.name, coordinate: item.coordinate, anchor: .bottom) {
                        FriendMapPin(friend: item.friend)
                            .onTapGesture { selectedFriend = item.friend }
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .ignoresSafeArea(edges: .bottom)

            VStack(spacing: 0) {
                filterBar
                if isGeocoding && geocoded.isEmpty {
                    ProgressView("Locating friends...")
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding(.top, 8)
                }
            }
        }
        .overlay(alignment: .bottom) {
            legendOverlay.padding(.bottom, 32)
        }
        .sheet(item: $selectedFriend) { friend in
            NavigationStack { FriendDetailView(friend: friend) }
                .presentationDetents([.medium, .large])
        }
        .task { await geocodeFriends() }
        .onChange(of: friends.count) { Task { await geocodeFriends() } }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(MapFilter.allCases, id: \.self) { filter in
                    Button(filter.rawValue) {
                        mapFilter = filter
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(mapFilter == filter ? .orange : nil)
                    .buttonBorderShape(.capsule)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(.ultraThinMaterial)
    }

    private var legendOverlay: some View {
        HStack(spacing: 8) {
            legendPill(color: UrgencyTier.good.color,    label: "Good")
            legendPill(color: UrgencyTier.checkIn.color, label: "Check in")
            legendPill(color: UrgencyTier.overdue.color, label: "Overdue")
        }
        .padding(8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private func legendPill(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption2).fontWeight(.medium)
        }
        .padding(.horizontal, 8).padding(.vertical, 5)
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
                    .shadow(color: friend.urgencyTier.color.opacity(0.4), radius: 6, y: 3)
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

    for (name, closeness, city, code) in [
        ("Alex Chen",    ClosenessLevel.close,   "New York",    "US"),
        ("Maya Johnson", .close,                  "San Francisco","US"),
        ("Jordan Lee",   .regular,                "London",      "GB"),
        ("Sam Torres",   .casual,                 "Mexico City", "MX"),
    ] {
        let friend = Friend(name: name, closeness: closeness, city: city, countryCode: code)
        container.mainContext.insert(friend)
    }

    return FriendMapView()
        .modelContainer(container)
}

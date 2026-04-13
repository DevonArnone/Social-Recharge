//
//  FriendMapView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import SwiftUI
import SwiftData
import MapKit
import CoreLocation

struct FriendMapView: View {
    @Query private var friends: [Friend]

    @State private var geocoded: [UUID: CLLocationCoordinate2D] = [:]
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedFriend: Friend? = nil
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
                                .onTapGesture {
                                    selectedFriend = item.friend
                                }
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .ignoresSafeArea(edges: .bottom)

                // Loading indicator while geocoding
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
            .task {
                await geocodeFriends()
            }
        }
    }

    // MARK: - Legend

    private var legendOverlay: some View {
        HStack(spacing: 10) {
            legendPill(color: UrgencyTier.good.color,    label: "Good")
            legendPill(color: UrgencyTier.checkIn.color, label: "Check in")
            legendPill(color: UrgencyTier.overdue.color, label: "Overdue")
        }
    }

    private func legendPill(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.caption2).fontWeight(.medium)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    // MARK: - Geocoding

    private func geocodeFriends() async {
        isGeocoding = true
        for friend in friends {
            guard geocoded[friend.id] == nil else { continue }
            let parts = [friend.city, friend.country].compactMap { $0 }
            guard !parts.isEmpty else { continue }
            let query = parts.joined(separator: ", ")
            if let coord = try? await GeocodingService.shared.coordinate(for: query) {
                geocoded[friend.id] = coord
            }
        }
        isGeocoding = false
    }
}

// MARK: - Map Pin

struct FriendMapPin: View {
    let friend: Friend

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(friend.urgencyTier.color)
                    .frame(width: 48, height: 48)
                    .shadow(color: friend.urgencyTier.color.opacity(0.45), radius: 5, y: 2)
                AvatarView(name: friend.name, photoURL: friend.photoURL, size: 40)
            }
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 12))
                .foregroundStyle(friend.urgencyTier.color)
                .offset(y: -3)
        }
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let sampleData: [(String, ClosenessLevel, String, String?)] = [
        ("Alex Chen",    .close,  "New York",      "United States"),
        ("Maya Johnson", .close,  "San Francisco", "United States"),
        ("Jordan Lee",   .good,   "London",        "United Kingdom"),
        ("Sam Torres",   .casual, "Mexico City",   "Mexico"),
    ]
    for (name, closeness, city, country) in sampleData {
        let friend = Friend(name: name, closeness: closeness, city: city, country: country)
        container.mainContext.insert(friend)
    }

    return FriendMapView()
        .modelContainer(container)
}

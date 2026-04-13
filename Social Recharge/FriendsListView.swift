//
//  FriendsListView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/4/26.
//

import SwiftUI
import SwiftData

struct FriendsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var friends: [Friend]

    @State private var showingAddFriend = false
    @State private var isSeeding = false

    private let service = RandomUserService()
    private var sorted: [Friend] { friends.sorted { $0.urgencyScore > $1.urgencyScore } }

    var body: some View {
        NavigationStack {
            Group {
                if friends.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(sorted) { friend in
                                NavigationLink(destination: FriendDetailView(friend: friend)) {
                                    FriendCard(friend: friend)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Friends")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAddFriend = true } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        Task { await seedFromAPI() }
                    } label: {
                        Label("Load Demo Friends", systemImage: "arrow.down.circle")
                    }
                    .disabled(isSeeding)
                }
            }
            .sheet(isPresented: $showingAddFriend) {
                AddFriendView()
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.badge.plus")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
            Text("Add Your Friends")
                .font(.title2).fontWeight(.semibold)
            Text("Add contacts manually, or load demo data to see how the app works.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button {
                Task { await seedFromAPI() }
            } label: {
                HStack(spacing: 8) {
                    if isSeeding { ProgressView().tint(.white) }
                    Text(isSeeding ? "Loading..." : "Load Demo Friends")
                }
                .font(.headline)
                .padding(.horizontal, 28).padding(.vertical, 14)
                .background(Color.orange)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(isSeeding)

            Button("Add Manually") { showingAddFriend = true }
                .foregroundStyle(.orange)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // TODO: probably should show the user something if this keeps failing
    private func seedFromAPI() async {
        // don't re-seed if we already have data
        guard friends.isEmpty else { return }
        isSeeding = true

        let seedData: [(closeness: ClosenessLevel, daysAgo: Int?, type: InteractionType)] = [
            (.close,  3,   .hangout),
            (.close,  10,  .call),
            (.good,   5,   .text),
            (.good,   20,  .facetime),
            (.good,   30,  .text),
            (.good,   8,   .call),
            (.casual, 15,  .text),
            (.casual, 25,  .hangout),
            (.casual, 40,  .text),
            (.casual, nil, .call),
        ]

        do {
            let users = try await service.fetchFriends(count: seedData.count)
            // zip so we don't go out of bounds if the API returns fewer results
            for (user, seed) in zip(users, seedData) {
                let friend = Friend(
                    name: user.name,
                    closeness: seed.closeness,
                    photoURL: user.photoURL,
                    city: user.city,
                    country: user.country
                )
                modelContext.insert(friend)
                if let daysAgo = seed.daysAgo {
                    let interaction = Interaction(
                        type: seed.type,
                        date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
                    )
                    modelContext.insert(interaction)
                    friend.interactions.append(interaction)
                }
            }
        } catch {
            print("API fetch failed, falling back to mock data: \(error.localizedDescription)")
            seedMockFallback()
        }

        isSeeding = false
    }

    private func seedMockFallback() {
        let data: [(String, ClosenessLevel, Int?, InteractionType)] = [
            ("Alex Chen",       .close,  3,   .hangout),
            ("Maya Johnson",    .close,  10,  .call),
            ("Jordan Lee",      .good,   5,   .text),
            ("Sam Torres",      .good,   20,  .facetime),
            ("Riley Park",      .good,   30,  .text),
            ("Casey Williams",  .casual, 15,  .call),
            ("Drew Martinez",   .casual, 40,  .text),
            ("Morgan Silva",    .casual, nil, .text),
        ]
        for (name, closeness, days, type) in data {
            let friend = Friend(name: name, closeness: closeness)
            modelContext.insert(friend)
            if let d = days {
                let interaction = Interaction(
                    type: type,
                    date: Calendar.current.date(byAdding: .day, value: -d, to: .now)!
                )
                modelContext.insert(interaction)
                friend.interactions.append(interaction)
            }
        }
    }
}

// MARK: - Friend Card

struct FriendCard: View {
    let friend: Friend

    var body: some View {
        HStack(spacing: 0) {
            // Urgency color stripe on the left
            Rectangle()
                .fill(friend.urgencyTier.color)
                .frame(width: 4)

            HStack(spacing: 12) {
                AvatarView(name: friend.name, photoURL: friend.photoURL, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(friend.name)
                        .font(.headline).foregroundStyle(.primary)
                    HStack(spacing: 4) {
                        Text(friend.lastContactLabel)
                            .font(.subheadline).foregroundStyle(.secondary)
                        Text("·").foregroundStyle(Color(.tertiaryLabel))
                        Text(friend.closeness.rawValue)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .padding()
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Avatar View

struct AvatarView: View {
    let name: String
    let photoURL: String?
    let size: CGFloat

    var body: some View {
        if let urlStr = photoURL, let url = URL(string: urlStr) {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                initialsCircle
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        } else {
            initialsCircle
        }
    }

    private var initialsCircle: some View {
        Circle()
            .fill(Color.orange.opacity(0.18))
            .frame(width: size, height: size)
            .overlay(
                Text(name.prefix(1).uppercased())
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(.orange)
            )
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let sampleData: [(String, ClosenessLevel, Int, InteractionType)] = [
        ("Alex Chen",      .close,  3,  .hangout),
        ("Maya Johnson",   .close,  10, .call),
        ("Jordan Lee",     .good,   20, .text),
        ("Sam Torres",     .good,   30, .facetime),
        ("Casey Williams", .casual, 3,  .text),
    ]
    for (name, closeness, daysAgo, type) in sampleData {
        let friend = Friend(name: name, closeness: closeness)
        let interaction = Interaction(
            type: type,
            date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
        )
        container.mainContext.insert(friend)
        container.mainContext.insert(interaction)
        friend.interactions.append(interaction)
    }

    return FriendsListView()
        .modelContainer(container)
}

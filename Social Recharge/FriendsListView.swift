import SwiftUI
import SwiftData

enum FriendFilter: String, CaseIterable {
    case all = "All"
    case needsAttention = "Needs Attention"
    case doingWell = "Doing Well"
}

enum FriendSort: String, CaseIterable {
    case mostUrgent = "Most Urgent"
    case recentlyContacted = "Recently Contacted"
    case nameAZ = "Name A–Z"
}

//
//  FriendListView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/9/26.
//

struct FriendsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var friends: [Friend]

    @State private var searchText = ""
    @State private var selectedFilter: FriendFilter = .all
    @State private var selectedSort: FriendSort = .mostUrgent
    @State private var showingAddFriend = false
    @State private var friendToEdit: Friend?
    @State private var isSeeding = false

    private var displayedFriends: [Friend] {
        var result = friends

        if !searchText.isEmpty {
            result = result.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }

        switch selectedFilter {
        case .all: break
        case .needsAttention: result = result.filter { $0.urgencyTier != .good }
        case .doingWell:      result = result.filter { $0.urgencyTier == .good }
        }

        switch selectedSort {
        case .mostUrgent:
            result.sort { $0.urgencyScore > $1.urgencyScore }
        case .recentlyContacted:
            result.sort { $0.lastContactDate > $1.lastContactDate }
        case .nameAZ:
            result.sort { $0.name < $1.name }
        }

        return result
    }

    var body: some View {
        NavigationStack {
            Group {
                if friends.isEmpty {
                    emptyState
                } else {
                    List {
                        filterRow
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)

                        if displayedFriends.isEmpty {
                            noResultsRow
                        } else {
                            ForEach(displayedFriends) { friend in
                                NavigationLink(destination: FriendDetailView(friend: friend)) {
                                    FriendRow(friend: friend)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        modelContext.delete(friend)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    Button { friendToEdit = friend } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    .tint(.orange)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .searchable(text: $searchText, prompt: "Search friends")
            .navigationTitle("Friends")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAddFriend = true } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Menu {
                        ForEach(FriendSort.allCases, id: \.self) { sort in
                            Button {
                                selectedSort = sort
                            } label: {
                                if selectedSort == sort {
                                    Label(sort.rawValue, systemImage: "checkmark")
                                } else {
                                    Text(sort.rawValue)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        Task { await seedDemoData() }
                    } label: {
                        Label("Load Demo Friends", systemImage: "arrow.down.circle")
                    }
                    .disabled(isSeeding || !friends.isEmpty)
                }
            }
            .sheet(isPresented: $showingAddFriend) {
                AddFriendView()
            }
            .sheet(item: $friendToEdit) { friend in
                AddFriendView(existing: friend)
            }
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FriendFilter.allCases, id: \.self) { filter in
                    Button(filter.rawValue) {
                        selectedFilter = filter
                    }
                    .buttonStyle(.bordered)
                    .tint(selectedFilter == filter ? .orange : nil)
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private var noResultsRow: some View {
        Text("No friends match your search")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding()
            .listRowBackground(Color.clear)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Friends Yet", systemImage: "person.badge.plus")
        } description: {
            Text("Add contacts to start tracking your connections.")
        } actions: {
            Button("Add Friend") { showingAddFriend = true }
                .buttonStyle(.borderedProminent)
                .tint(.orange)

            Button {
                Task { await seedDemoData() }
            } label: {
                HStack(spacing: 6) {
                    if isSeeding { ProgressView().controlSize(.mini) }
                    Text(isSeeding ? "Loading..." : "Load Demo Friends")
                }
            }
            .buttonStyle(.bordered)
            .disabled(isSeeding)
        }
    }

    private func seedDemoData() async {
        guard friends.isEmpty else { return }
        isSeeding = true

        let seedMeta: [(closeness: ClosenessLevel, rel: String, daysAgo: Int?, type: InteractionType)] = [
            (.close,   "Friend",    3,   .hangout),
            (.close,   "Family",    10,  .call),
            (.regular, "Friend",    5,   .text),
            (.regular, "Colleague", 20,  .facetime),
            (.regular, "Friend",    30,  .text),
            (.regular, "Friend",    8,   .call),
            (.casual,  "Colleague", 15,  .text),
            (.casual,  "Friend",    25,  .hangout),
            (.casual,  "Friend",    40,  .text),
            (.casual,  "Family",    nil, .call),
        ]

        do {
            let users = try await RandomUserService().fetchFriends(count: seedMeta.count)
            for (user, meta) in zip(users, seedMeta) {
                let friend = Friend(
                    name: user.name,
                    relationshipType: meta.rel,
                    closeness: meta.closeness,
                    city: user.city,
                    photoURL: user.photoURL
                )
                modelContext.insert(friend)
                if let daysAgo = meta.daysAgo {
                    let interaction = Interaction(
                        type: meta.type,
                        date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
                    )
                    modelContext.insert(interaction)
                    friend.interactions.append(interaction)
                }
            }
        } catch {
            seedMockFallback()
        }

        isSeeding = false
    }

    private func seedMockFallback() {
        let data: [(String, String, ClosenessLevel, Int?, InteractionType, String)] = [
            ("Alex Chen",      "Friend",    .close,   3,   .hangout, "New York"),
            ("Maya Johnson",   "Family",    .close,   10,  .call,    "Chicago"),
            ("Jordan Lee",     "Friend",    .regular, 5,   .text,    "Los Angeles"),
            ("Sam Torres",     "Colleague", .regular, 20,  .facetime,"Austin"),
            ("Riley Park",     "Friend",    .regular, 30,  .text,    "Seattle"),
            ("Casey Williams", "Colleague", .casual,  15,  .call,    "Boston"),
            ("Drew Martinez",  "Friend",    .casual,  40,  .text,    "Miami"),
            ("Morgan Silva",   "Family",    .casual,  nil, .text,    "Denver"),
        ]
        for (name, rel, closeness, days, type, city) in data {
            let friend = Friend(name: name, relationshipType: rel, closeness: closeness, city: city)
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

struct FriendRow: View {
    let friend: Friend

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(friend: friend, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(friend.name)
                        .font(.headline)
                    if !friend.flagEmoji.isEmpty {
                        Text(friend.flagEmoji)
                            .font(.subheadline)
                    }
                }
                HStack(spacing: 4) {
                    Text(friend.lastContactLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(Color(.tertiaryLabel))
                    Text(friend.relationshipType)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(friend.urgencyTier.label)
                .font(.caption2).fontWeight(.medium)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(friend.urgencyTier.color.opacity(0.12))
                .foregroundStyle(friend.urgencyTier.color)
                .clipShape(Capsule())
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let sampleData: [(String, ClosenessLevel, Int, InteractionType)] = [
        ("Alex Chen",      .close,   3,  .hangout),
        ("Maya Johnson",   .close,   10, .call),
        ("Jordan Lee",     .regular, 20, .text),
        ("Sam Torres",     .regular, 30, .facetime),
        ("Casey Williams", .casual,  3,  .text),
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

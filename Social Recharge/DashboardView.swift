import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var friends: [Friend]
    @Query private var interactions: [Interaction]

    @State private var showingLog = false
    @State private var logTarget: Friend?
    @State private var showingAddFriend = false
    @State private var isSeeding = false

    private let weeklyGoal = 5

    private var overdueCount: Int { friends.filter { $0.urgencyTier == .overdue }.count }
    private var checkInCount: Int { friends.filter { $0.urgencyTier == .checkIn }.count }

    private var priorityFriend: Friend? {
        friends.max(by: { $0.urgencyScore < $1.urgencyScore })
    }

    private var reachOutNext: [Friend] {
        friends
            .filter { $0.urgencyTier != .good }
            .sorted { $0.urgencyScore > $1.urgencyScore }
            .prefix(3)
            .map { $0 }
    }

    private var weekInteractions: Int {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: .now)!
        return interactions.filter { $0.date >= start }.count
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        statChips
                        if friends.isEmpty {
                            emptyState
                        } else {
                            if let top = priorityFriend, top.urgencyTier != .good {
                                topPriorityCard(top)
                            }
                            if reachOutNext.count > 1 {
                                reachOutSection
                            }
                            weeklyGoalCard
                        }
                    }
                    .padding()
                    .padding(.bottom, 80)
                }
                .background(Color(.systemGroupedBackground))

                fab
                    .padding(.trailing, 20)
                    .padding(.bottom, 24)
            }
            .navigationTitle("Social Recharge")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAddFriend = true } label: {
                        Image(systemName: "person.badge.plus")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        Task { await seedDemoData() }
                    } label: {
                        Label(
                            friends.isEmpty ? "Load Demo Data" : "Reset Demo Data",
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .disabled(isSeeding)
                }
            }
            .sheet(isPresented: $showingAddFriend) {
                AddFriendView()
            }
            .sheet(item: $logTarget) { friend in
                LogInteractionView(friend: friend)
            }
        }
    }

    private var statChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                DashChip(value: "\(overdueCount)",    label: "Overdue",    color: overdueCount > 0 ? .red : .secondary)
                DashChip(value: "\(checkInCount)",    label: "Check in",   color: checkInCount > 0 ? .orange : .secondary)
                DashChip(value: "\(weekInteractions)",label: "This week",  color: .blue)
                DashChip(value: "\(friends.count)",   label: "Total",      color: .secondary)
            }
            .padding(.horizontal, 1)
        }
    }

    private func topPriorityCard(_ friend: Friend) -> some View {
        NavigationLink(destination: FriendDetailView(friend: friend)) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(friend.urgencyTier.color, lineWidth: 3)
                        .frame(width: 74, height: 74)
                    AvatarView(friend: friend, size: 66)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Label("Top Priority", systemImage: friend.urgencyTier.icon)
                        .font(.caption).fontWeight(.semibold)
                        .foregroundStyle(friend.urgencyTier.color)
                    Text(friend.name)
                        .font(.title3).fontWeight(.bold)
                        .foregroundStyle(.primary)
                    Text(friend.lastContactLabel)
                        .font(.subheadline)
                        .foregroundStyle(friend.urgencyTier.color)
                    if !friend.city.isEmpty {
                        Label(friend.city, systemImage: "mappin")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()

                Button {
                    logTarget = friend
                } label: {
                    Text("Reach Out")
                        .font(.caption).fontWeight(.semibold)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(friend.urgencyTier.color)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(friend.urgencyTier.color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(friend.urgencyTier.color.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var reachOutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Reach Out Next")
                .font(.headline)

            ForEach(reachOutNext) { friend in
                NavigationLink(destination: FriendDetailView(friend: friend)) {
                    HStack(spacing: 12) {
                        AvatarView(friend: friend, size: 44)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(friend.name).font(.subheadline).fontWeight(.semibold)
                            Text(friend.lastContactLabel)
                                .font(.caption).foregroundStyle(friend.urgencyTier.color)
                        }
                        Spacer()
                        Circle()
                            .fill(friend.urgencyTier.color)
                            .frame(width: 8, height: 8)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing) {
                    Button {
                        logTarget = friend
                    } label: {
                        Label("Log", systemImage: "plus.circle")
                    }
                    .tint(.orange)
                }
            }
        }
    }

    private var weeklyGoalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weekly Goal")
                    .font(.headline)
                Spacer()
                Text("\(weekInteractions) / \(weeklyGoal)")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundStyle(weekInteractions >= weeklyGoal ? .green : .orange)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.systemFill))
                        .frame(height: 10)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(weekInteractions >= weeklyGoal ? Color.green : Color.orange)
                        .frame(
                            width: geo.size.width * min(CGFloat(weekInteractions) / CGFloat(weeklyGoal), 1.0),
                            height: 10
                        )
                        .animation(.spring(duration: 0.5), value: weekInteractions)
                }
            }
            .frame(height: 10)

            Text(weekInteractions >= weeklyGoal ? "Goal reached this week 🎉" : "\(weeklyGoal - weekInteractions) more to hit your weekly goal")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var fab: some View {
        Button {
            if let first = priorityFriend {
                logTarget = first
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .fontWeight(.semibold)
                Text("Log Interaction")
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.orange)
            .foregroundStyle(.white)
            .clipShape(Capsule())
            .shadow(color: .orange.opacity(0.4), radius: 8, y: 4)
        }
        .disabled(friends.isEmpty)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("No friends yet")
                .font(.title3).fontWeight(.semibold)
            Text("Add contacts or load demo data to get started.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 50)
    }

    private func seedDemoData() async {
        isSeeding = true
        for friend in friends { modelContext.delete(friend) }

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

struct DashChip: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.title3).fontWeight(.bold)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct StatPill: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2).fontWeight(.bold)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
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

    return DashboardView()
        .modelContainer(container)
}

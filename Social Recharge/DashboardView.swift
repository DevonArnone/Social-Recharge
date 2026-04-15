import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query private var friends: [Friend]

    private var urgentFriends: [Friend] {
        friends
            .filter { $0.urgencyTier != .good }
            .sorted { $0.urgencyScore > $1.urgencyScore }
    }

    private var wellFriends: [Friend] {
        friends
            .filter { $0.urgencyTier == .good }
            .sorted { $0.lastContactDate > $1.lastContactDate }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        StatPill(
                            value: "\(urgentFriends.count)",
                            label: "Need attention",
                            color: urgentFriends.isEmpty ? .green : .orange
                        )
                        StatPill(value: "\(wellFriends.count)", label: "Doing well",  color: .green)
                        StatPill(value: "\(friends.count)",     label: "Total",       color: .blue)
                    }

                    if friends.isEmpty {
                        emptyState
                    } else {
                        if let topFriend = urgentFriends.first {
                            priorityCard(for: topFriend)
                        }

                        if urgentFriends.count > 1 {
                            friendSection(
                                title: "Also Reach Out",
                                friends: Array(urgentFriends.dropFirst())
                            )
                        }

                        if !wellFriends.isEmpty {
                            friendSection(title: "Doing Well", friends: wellFriends)
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Social Recharge")
        }
    }

    private func priorityCard(for friend: Friend) -> some View {
        NavigationLink(destination: FriendDetailView(friend: friend)) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(friend.urgencyTier.color, lineWidth: 3)
                        .frame(width: 70, height: 70)
                    AvatarView(friend: friend, size: 62)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Label("Most Urgent", systemImage: friend.urgencyTier.icon)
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
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .padding()
            .background(friend.urgencyTier.color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(friend.urgencyTier.color.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func friendSection(title: String, friends: [Friend]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            ForEach(friends) { friend in
                NavigationLink(destination: FriendDetailView(friend: friend)) {
                    friendRowCard(friend)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func friendRowCard(_ friend: Friend) -> some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(friend.urgencyTier.color)
                .frame(width: 4)

            HStack(spacing: 12) {
                AvatarView(friend: friend, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(friend.name)
                        .font(.headline).foregroundStyle(.primary)
                    HStack(spacing: 4) {
                        Text(friend.lastContactLabel)
                            .font(.subheadline).foregroundStyle(.secondary)
                        Text("·").foregroundStyle(Color(.tertiaryLabel))
                        Text(friend.relationshipType)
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

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("No friends yet")
                .font(.title3).fontWeight(.semibold)
            Text("Head to the Friends tab to add contacts.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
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

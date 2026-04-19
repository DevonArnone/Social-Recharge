import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var friends: [Friend]
    @Query private var interactions: [Interaction]

    @State private var showingLog = false
    @State private var logTarget: Friend?
    @State private var showingAddFriend = false
    @State private var showingSettings = false
    @State private var isSeeding = false
    @State private var appeared = false

    private var prefs: AppPreferences { AppPreferences.shared }

    private var overdueCount: Int  { friends.filter { $0.urgencyTier == .overdue }.count }
    private var checkInCount: Int  { friends.filter { $0.urgencyTier == .checkIn }.count }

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

    private var connectionStreak: Int {
        let cal = Calendar.current
        var streak = 0
        var offset = 0
        while offset < 52 {
            let ref = cal.date(byAdding: .weekOfYear, value: -offset, to: .now)!
            let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: ref)
            guard let weekStart = cal.date(from: comps) else { break }
            let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart)!
            if interactions.contains(where: { $0.date >= weekStart && $0.date < weekEnd }) {
                streak += 1
            } else {
                break
            }
            offset += 1
        }
        return streak
    }

    private var upcomingBirthdays: [Friend] {
        friends
            .filter { ($0.daysUntilBirthday ?? 999) <= 7 }
            .sorted { ($0.daysUntilBirthday ?? 999) < ($1.daysUntilBirthday ?? 999) }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        greetingHeader
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 8)

                        statChips
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)

                        if friends.isEmpty {
                            emptyState
                        } else {
                            birthdayBanner
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 14)

                            if let top = priorityFriend, top.urgencyTier != .good {
                                topPriorityCard(top)
                                    .opacity(appeared ? 1 : 0)
                                    .offset(y: appeared ? 0 : 16)
                            }

                            if reachOutNext.count > 1 {
                                reachOutSection
                                    .opacity(appeared ? 1 : 0)
                                    .offset(y: appeared ? 0 : 20)
                            }

                            weeklyGoalCard
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 24)

                            streakCard
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 28)
                        }
                    }
                    .padding()
                    .padding(.bottom, 90)
                }
                .background(Color(.systemGroupedBackground))

                fab
                    .padding(.trailing, 20)
                    .padding(.bottom, 28)
            }
            .navigationTitle("Social Recharge")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAddFriend = true } label: {
                        Image(systemName: "person.badge.plus")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button { showingSettings = true } label: {
                        Label("Settings", systemImage: "gear")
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
            .sheet(isPresented: $showingAddFriend) { AddFriendView() }
            .sheet(item: $logTarget) { friend in LogInteractionView(friend: friend) }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            .onAppear {
                withAnimation(.spring(duration: 0.55, bounce: 0.1).delay(0.1)) {
                    appeared = true
                }
            }
        }
    }

    // MARK: - Header

    private var greetingHeader: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(greetingText)
                .font(.title2).fontWeight(.bold)
            Text(friends.isEmpty
                 ? "Add your first friend to get started."
                 : summaryLine)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: .now)
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    private var summaryLine: String {
        if overdueCount > 0 {
            return "\(overdueCount) friend\(overdueCount == 1 ? "" : "s") need\(overdueCount == 1 ? "s" : "") your attention."
        }
        if checkInCount > 0 {
            return "\(checkInCount) friend\(checkInCount == 1 ? "" : "s") due for a check-in."
        }
        return "You're all caught up — nice work!"
    }

    // MARK: - Stat Chips

    private var statChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                DashChip(value: "\(overdueCount)",     label: "Overdue",   icon: "exclamationmark.circle.fill", color: overdueCount > 0 ? .red : .secondary)
                DashChip(value: "\(checkInCount)",     label: "Check in",  icon: "clock.fill",                  color: checkInCount > 0 ? .orange : .secondary)
                DashChip(value: "\(weekInteractions)", label: "This week", icon: "checkmark.circle.fill",       color: .blue)
                DashChip(value: "\(friends.count)",    label: "Friends",   icon: "person.2.fill",               color: .secondary)
            }
            .padding(.horizontal, 1)
        }
    }

    // MARK: - Birthday Banner

    @ViewBuilder
    private var birthdayBanner: some View {
        if !upcomingBirthdays.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(upcomingBirthdays) { friend in
                    HStack(spacing: 12) {
                        Text("🎂").font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(friend.name)
                                .font(.subheadline).fontWeight(.semibold)
                            let days = friend.daysUntilBirthday ?? 0
                            Text(days == 0 ? "Birthday today!" : days == 1 ? "Birthday tomorrow!" : "Birthday in \(days) days")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { logTarget = friend } label: {
                            Text("Reach out")
                                .font(.caption).fontWeight(.semibold)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Color.orange.opacity(0.15))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
            .background(Color.yellow.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
            )
        }
    }

    // MARK: - Top Priority Card

    private func topPriorityCard(_ friend: Friend) -> some View {
        NavigationLink(destination: FriendDetailView(friend: friend)) {
            HStack(spacing: 16) {
                UrgencyRing(friend: friend, size: 72)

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
            .background(
                LinearGradient(
                    colors: [friend.urgencyTier.color.opacity(0.1), friend.urgencyTier.color.opacity(0.03)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(friend.urgencyTier.color.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Reach Out Section

    private var reachOutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Reach Out Next")
                    .font(.headline)
                Spacer()
                Text("\(reachOutNext.count) friend\(reachOutNext.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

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
                        Text(friend.urgencyTier.label)
                            .font(.caption2).fontWeight(.medium)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(friend.urgencyTier.color.opacity(0.12))
                            .foregroundStyle(friend.urgencyTier.color)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing) {
                    Button { logTarget = friend } label: {
                        Label("Log", systemImage: "plus.circle")
                    }
                    .tint(.orange)
                }
            }
        }
    }

    // MARK: - Weekly Goal Card

    private var weeklyGoalCard: some View {
        let goal = prefs.weeklyInteractionGoal
        let reached = weekInteractions >= goal
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weekly Goal")
                    .font(.headline)
                Spacer()
                Text("\(weekInteractions) / \(goal)")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundStyle(reached ? .green : .orange)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.systemFill))
                        .frame(height: 10)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(reached ? Color.green : Color.orange)
                        .frame(
                            width: geo.size.width * min(CGFloat(weekInteractions) / CGFloat(goal), 1),
                            height: 10
                        )
                        .animation(.spring(duration: 0.6), value: weekInteractions)
                }
            }
            .frame(height: 10)

            Text(reached
                 ? "Goal reached this week 🎉"
                 : "\(goal - weekInteractions) more to hit your weekly goal")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Streak Card

    @ViewBuilder
    private var streakCard: some View {
        if connectionStreak >= 2 {
            HStack(spacing: 14) {
                Text("🔥").font(.largeTitle)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(connectionStreak)-week streak")
                        .font(.headline)
                    Text("You've connected with someone every week.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(Color.orange.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.orange.opacity(0.2), lineWidth: 1)
            )
        }
    }

    // MARK: - FAB

    private var fab: some View {
        Button {
            if let first = priorityFriend {
                logTarget = first
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus").fontWeight(.semibold)
                if let top = priorityFriend, top.urgencyTier != .good {
                    Text("Reach out to \(top.name.components(separatedBy: " ").first ?? top.name)")
                        .fontWeight(.semibold)
                } else {
                    Text("Log Interaction").fontWeight(.semibold)
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.orange, in: Capsule())
            .shadow(color: .orange.opacity(0.4), radius: 12, y: 5)
        }
        .disabled(friends.isEmpty)
    }

    // MARK: - Empty State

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

    // MARK: - Actions

    private func seedDemoData() async {
        isSeeding = true
        try? DemoDataService.reset(in: modelContext)
        await DemoDataService.seed(in: modelContext)
        isSeeding = false
    }
}

// MARK: - Subviews

struct UrgencyRing: View {
    let friend: Friend
    let size: CGFloat
    @State private var progress: CGFloat = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemFill), lineWidth: 3)
                .frame(width: size, height: size)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    friend.urgencyTier.color,
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
            AvatarView(friend: friend, size: size - 10)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.2).delay(0.3)) {
                progress = min(friend.urgencyScore, 1)
            }
        }
        .onChange(of: friend.urgencyScore) { _, new in
            withAnimation(.spring(duration: 0.5)) {
                progress = min(new, 1)
            }
        }
    }
}

struct DashChip: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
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

    let cal = Calendar.current
    let sampleData: [(String, ClosenessLevel, Int, InteractionType, Date?)] = [
        ("Alex Chen",      .close,   3,  .hangout, cal.date(from: DateComponents(year: 1993, month: 4, day: 22))),
        ("Maya Johnson",   .close,   10, .call,    cal.date(from: DateComponents(year: 1991, month: 4, day: 20))),
        ("Jordan Lee",     .regular, 20, .text,    nil),
        ("Sam Torres",     .regular, 30, .facetime, nil),
        ("Casey Williams", .casual,  3,  .text,    nil),
    ]
    for (name, closeness, daysAgo, type, birthday) in sampleData {
        let friend = Friend(name: name, closeness: closeness, birthday: birthday)
        let interaction = Interaction(type: type, date: cal.date(byAdding: .day, value: -daysAgo, to: .now)!)
        container.mainContext.insert(friend)
        container.mainContext.insert(interaction)
        friend.interactions.append(interaction)
    }

    return DashboardView()
        .modelContainer(container)
}

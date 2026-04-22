//
//  SocialHealthView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/17/26.
//


import SwiftUI
import SwiftData
import Charts

struct SocialHealthView: View {
    @Query private var friends: [Friend]
    @Query private var interactions: [Interaction]

    @State private var quoteState: LoadingState<Quote> = .idle

    private var weeklyData: [(label: String, count: Int)] {
        let cal = Calendar.current
        let now = Date()
        return (0..<8).reversed().map { offset in
            let start = cal.date(byAdding: .weekOfYear, value: -offset, to: now)!
            let weekStart = cal.startOfDay(for: cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: start))!)
            let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart)!
            let count = interactions.filter { $0.date >= weekStart && $0.date < weekEnd }.count
            let label = offset == 0 ? "Now" : "W-\(offset)"
            return (label: label, count: count)
        }
    }

    private var thisMonthCount: Int {
        let cal = Calendar.current
        return interactions.filter { cal.isDate($0.date, equalTo: .now, toGranularity: .month) }.count
    }

    private var lastMonthCount: Int {
        let cal = Calendar.current
        let lastMonth = cal.date(byAdding: .month, value: -1, to: .now)!
        return interactions.filter { cal.isDate($0.date, equalTo: lastMonth, toGranularity: .month) }.count
    }

    private var monthTrendText: String {
        let diff = thisMonthCount - lastMonthCount
        if diff > 0 { return "You reached out \(diff) more time\(diff == 1 ? "" : "s") this month vs last" }
        if diff < 0 { return "You reached out \(abs(diff)) fewer time\(abs(diff) == 1 ? "" : "s") this month vs last" }
        return "Same number of interactions as last month"
    }

    private var topFriend: Friend? {
        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -30, to: .now)!
        let recent = interactions.filter { $0.date >= cutoff }
        let counts = Dictionary(grouping: recent, by: { $0.friend?.id })
            .mapValues(\.count)
        guard let (topId, _) = counts.max(by: { $0.value < $1.value }),
              let id = topId else { return nil }
        return friends.first(where: { $0.id == id })
    }

    private var goodCount: Int    { friends.filter { $0.urgencyTier == .good }.count }
    private var checkInCount: Int { friends.filter { $0.urgencyTier == .checkIn }.count }
    private var overdueCount: Int { friends.filter { $0.urgencyTier == .overdue }.count }

    var body: some View {
        NavigationStack {
            Group {
                if interactions.isEmpty && friends.isEmpty {
                    ContentUnavailableView(
                        "No Data Yet",
                        systemImage: "chart.bar",
                        description: Text("Add friends and log interactions to see your insights here.")
                    )
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            quoteCard
                            weeklyChart
                            trendCard
                            breakdownSection
                            if let top = topFriend {
                                topRelationshipCard(top)
                            }
                        }
                        .padding()
                    }
                    .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle("Insights")
        }
        .task { await loadQuote() }
    }

    @ViewBuilder
    private var quoteCard: some View {
        switch quoteState {
        case .loading:
            HStack(spacing: 12) {
                ProgressView().tint(.orange)
                Text("Loading quote...")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

        case .loaded(let quote):
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "quote.opening")
                    .font(.title2)
                    .foregroundStyle(.orange.opacity(0.6))
                Text(quote.text)
                    .font(.subheadline)
                    .italic()
                Text("— \(quote.author)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(
                LinearGradient(
                    colors: [Color.orange.opacity(0.08), Color.orange.opacity(0.03)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.orange.opacity(0.15), lineWidth: 1)
            )

        case .failed:
            HStack(spacing: 10) {
                Image(systemName: "wifi.slash").foregroundStyle(.secondary)
                Text("Quote unavailable")
                    .font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Button("Retry") { Task { await loadQuote() } }
                    .font(.caption).tint(.orange)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

        default:
            EmptyView()
        }
    }

    private var weeklyChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Last 8 Weeks")
                .font(.headline)
            Chart(weeklyData, id: \.label) { item in
                BarMark(
                    x: .value("Week", item.label),
                    y: .value("Interactions", item.count)
                )
                .foregroundStyle(Color.orange.gradient)
                .cornerRadius(5)
            }
            .frame(height: 160)
            .chartXAxis {
                AxisMarks { AxisValueLabel().font(.caption2) }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) {
                    AxisGridLine()
                    AxisValueLabel().font(.caption2)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var trendCard: some View {
        HStack(spacing: 14) {
            Image(systemName: thisMonthCount >= lastMonthCount ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                .font(.title2)
                .foregroundStyle(thisMonthCount >= lastMonthCount ? .green : .orange)
            VStack(alignment: .leading, spacing: 3) {
                Text("Month over Month")
                    .font(.caption).fontWeight(.semibold).foregroundStyle(.secondary)
                Text(monthTrendText)
                    .font(.subheadline)
            }
            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var breakdownSection: some View {
        HStack(spacing: 10) {
            StatPill(value: "\(overdueCount)",  label: "Overdue",  color: overdueCount > 0 ? .red : .secondary)
            StatPill(value: "\(checkInCount)",  label: "Check in", color: checkInCount > 0 ? .orange : .secondary)
            StatPill(value: "\(goodCount)",     label: "Good",     color: .green)
        }
    }

    private func topRelationshipCard(_ friend: Friend) -> some View {
        HStack(spacing: 14) {
            AvatarView(friend: friend, size: 50)
            VStack(alignment: .leading, spacing: 3) {
                Text("Top Relationship (30 days)")
                    .font(.caption).fontWeight(.semibold).foregroundStyle(.secondary)
                Text(friend.name)
                    .font(.subheadline).fontWeight(.semibold)
                Text(friend.relationshipType)
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "star.fill")
                .foregroundStyle(.orange)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func loadQuote() async {
        quoteState = .loading
        do {
            quoteState = .loaded(try await QuoteService.fetchRandom())
        } catch {
            quoteState = .failed(error)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let friendDefs: [(String, ClosenessLevel)] = [
        ("Alex Chen",    .close),
        ("Maya Johnson", .close),
        ("Jordan Lee",   .regular),
        ("Sam Torres",   .casual),
    ]
    var createdFriends: [Friend] = []
    for (name, closeness) in friendDefs {
        let friend = Friend(name: name, closeness: closeness)
        container.mainContext.insert(friend)
        createdFriends.append(friend)
    }

    let defs: [(InteractionType, Int, Int)] = [
        (.hangout,  0,  3), (.call,     0, 35),
        (.text,     1, 10), (.facetime, 1, 42),
        (.text,     2,  7), (.call,     2, 28),
        (.text,     3, 20), (.hangout,  3, 55),
    ]
    for (type, friendIdx, daysAgo) in defs {
        let interaction = Interaction(
            type: type,
            date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
        )
        container.mainContext.insert(interaction)
        createdFriends[friendIdx].interactions.append(interaction)
    }

    return SocialHealthView()
        .modelContainer(container)
}

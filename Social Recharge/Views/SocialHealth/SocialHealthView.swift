//
//  SocialHealthView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import SwiftUI
import SwiftData
import Charts

struct SocialHealthView: View {
    @Query private var friends: [Friend]
    @Query private var interactions: [Interaction]

    // MARK: - Computed data

    private var monthlyData: [(month: String, count: Int)] {
        let cal = Calendar.current
        let now = Date()
        return (0..<6).reversed().map { offset in
            let date = cal.date(byAdding: .month, value: -offset, to: now)!
            let label = date.formatted(.dateTime.month(.abbreviated))
            let count = interactions.filter {
                cal.isDate($0.date, equalTo: date, toGranularity: .month)
            }.count
            return (month: label, count: count)
        }
    }

    private var typeData: [(type: InteractionType, count: Int)] {
        InteractionType.allCases.compactMap { type in
            let count = interactions.filter { $0.type == type }.count
            guard count > 0 else { return nil }
            return (type: type, count: count)
        }
    }

    private var socialHealthScore: Int {
        guard !friends.isEmpty else { return 0 }
        let good = friends.filter { $0.urgencyTier == .good }.count
        return Int(Double(good) / Double(friends.count) * 100)
    }

    private var scoreColor: Color {
        switch socialHealthScore {
        case 70...: return .green
        case 40...: return .orange
        default:    return .red
        }
    }

    private var scoreLabel: String {
        switch socialHealthScore {
        case 70...: return "Staying connected"
        case 40...: return "Could use some outreach"
        default:    return "Time to reconnect"
        }
    }

    private var thisMonthCount: Int {
        let cal = Calendar.current
        return interactions.filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) }.count
    }

    private var friendsContactedThisMonth: Int {
        let cal = Calendar.current
        let recent = interactions.filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) }
        return Set(recent.compactMap { $0.friend?.id }).count
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            if interactions.isEmpty {
                ContentUnavailableView(
                    "No Data Yet",
                    systemImage: "chart.bar",
                    description: Text("Start logging interactions with friends to see your social health trends here.")
                )
                .navigationTitle("Social Health")
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        healthScoreCard

                        HStack(spacing: 12) {
                            StatPill(value: "\(interactions.count)", label: "Total logs",      color: .blue)
                            StatPill(value: "\(thisMonthCount)",     label: "This month",     color: .orange)
                            StatPill(value: "\(friendsContactedThisMonth)", label: "Friends reached", color: .green)
                        }

                        // Monthly activity
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Monthly Activity")
                                .font(.headline)
                            Chart(monthlyData, id: \.month) { item in
                                BarMark(
                                    x: .value("Month", item.month),
                                    y: .value("Interactions", item.count)
                                )
                                .foregroundStyle(Color.orange.gradient)
                                .cornerRadius(6)
                            }
                            .frame(height: 160)
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel()
                                        .font(.caption2)
                                }
                            }
                            .chartYAxis {
                                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                                    AxisGridLine()
                                    AxisValueLabel()
                                        .font(.caption2)
                                }
                            }
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        // Type breakdown (only useful with more than one type logged)
                        if typeData.count > 1 {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("How You Connect")
                                    .font(.headline)
                                HStack(alignment: .center, spacing: 24) {
                                    Chart(typeData, id: \.type) { item in
                                        SectorMark(
                                            angle: .value("Count", item.count),
                                            innerRadius: .ratio(0.55),
                                            angularInset: 2
                                        )
                                        .foregroundStyle(by: .value("Type", item.type.rawValue))
                                        .cornerRadius(4)
                                    }
                                    .chartForegroundStyleScale([
                                        "Text":     Color.blue,
                                        "Call":     Color.green,
                                        "Hung out": Color.orange,
                                        "FaceTime": Color.purple,
                                    ])
                                    .chartLegend(.hidden)
                                    .frame(width: 130, height: 130)

                                    // Manual legend since chartLegend is hidden
                                    VStack(alignment: .leading, spacing: 10) {
                                        ForEach(typeData, id: \.type) { item in
                                            HStack(spacing: 8) {
                                                Circle()
                                                    .fill(colorForType(item.type))
                                                    .frame(width: 10, height: 10)
                                                VStack(alignment: .leading, spacing: 1) {
                                                    Text(item.type.rawValue)
                                                        .font(.caption).fontWeight(.medium)
                                                    Text("\(item.count) \(item.count == 1 ? "time" : "times")")
                                                        .font(.caption2).foregroundStyle(.secondary)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding()
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Social Health")
            }
        }
    }

    // MARK: - Health Score Card

    private var healthScoreCard: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Social Score")
                    .font(.caption).fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                Text("\(socialHealthScore)%")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(scoreColor)
                Text(scoreLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ZStack {
                Circle()
                    .stroke(Color(.systemFill), lineWidth: 8)
                    .frame(width: 80, height: 80)
                Circle()
                    .trim(from: 0, to: CGFloat(socialHealthScore) / 100)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.8), value: socialHealthScore)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func colorForType(_ type: InteractionType) -> Color {
        switch type {
        case .text:     return .blue
        case .call:     return .green
        case .hangout:  return .orange
        case .facetime: return .purple
        }
    }
}

// MARK: - Preview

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

    // Spread interactions across different months and types
    let interactionDefs: [(InteractionType, Int, Int)] = [
        (.hangout,  0,  3),
        (.call,     0, 35),
        (.text,     1, 10),
        (.facetime, 1, 42),
        (.text,     2,  7),
        (.call,     2, 28),
        (.text,     3, 20),
        (.hangout,  3, 55),
    ]
    for (type, friendIdx, daysAgo) in interactionDefs {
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

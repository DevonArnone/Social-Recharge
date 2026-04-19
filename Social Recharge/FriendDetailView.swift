import SwiftUI
import SwiftData

struct FriendDetailView: View {
    let friend: Friend

    @Environment(\.modelContext) private var modelContext
    @State private var showingLog = false
    @State private var showingEdit = false
    @State private var weather: LoadingState<WeatherData> = .idle
    @State private var countryInfo: LoadingState<CountryInfo> = .idle
    @State private var holidays: LoadingState<[Holiday]> = .idle

    private var sortedInteractions: [Interaction] {
        friend.interactions.sorted { $0.date > $1.date }
    }

    private var checkInMessage: String {
        let firstName = friend.name.components(separatedBy: " ").first ?? friend.name
        var parts: [String] = ["Hey \(firstName)!"]

        if friend.daysSinceContact > 1 {
            parts.append("It's been \(friend.lastContactLabel) — was just thinking about you.")
        }

        if case .loaded(let list) = holidays, let next = list.first, next.daysUntil <= 7 {
            let cityText = friend.city.isEmpty ? "" : " in \(friend.city)"
            parts.append("Hope you have a great \(next.name)\(cityText)! \(friend.flagEmoji)")
        } else if !friend.city.isEmpty {
            parts.append("Hope things are great in \(friend.city)!")
        } else {
            parts.append("Hope you're doing well!")
        }

        return parts.joined(separator: " ")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                profileHeader
                healthScoreCard
                urgencyCard
                weatherCard
                holidayCard

                VStack(spacing: 10) {
                    Button { showingLog = true } label: {
                        Label("Log Interaction", systemImage: "plus.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    ShareLink(item: checkInMessage) {
                        Label("Send Check-In", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.secondarySystemGroupedBackground))
                            .foregroundStyle(.orange)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                            )
                    }
                }

                if !friend.interactions.isEmpty {
                    interactionHistory
                }

                if !friend.notes.isEmpty {
                    notesCard
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(friend.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showingEdit = true }
            }
        }
        .sheet(isPresented: $showingLog) {
            LogInteractionView(friend: friend)
        }
        .sheet(isPresented: $showingEdit) {
            AddFriendView(existing: friend)
        }
        .task {
            async let w: () = loadWeather()
            async let c: () = loadCountry()
            async let h: () = loadHolidays()
            await w; await c; await h
        }
    }

    // MARK: - Profile Header

    private var profileHeader: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [friend.urgencyTier.color.opacity(0.2), .clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 56
                        )
                    )
                    .frame(width: 120, height: 120)
                Circle()
                    .stroke(friend.urgencyTier.color, lineWidth: 3)
                    .frame(width: 98, height: 98)
                AvatarView(friend: friend, size: 90)
            }

            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Text(friend.name)
                        .font(.title2).fontWeight(.bold)
                    let flag = countryInfo.value?.flag ?? friend.flagEmoji
                    if !flag.isEmpty {
                        Text(flag).font(.title2)
                    }
                }

                if let days = friend.daysUntilBirthday {
                    let label = days == 0 ? "🎂 Birthday today!"
                              : days == 1 ? "🎂 Birthday tomorrow!"
                              : "🎂 Birthday in \(days) days"
                    Text(label)
                        .font(.caption).fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }

                if !friend.city.isEmpty {
                    Label(friend.city, systemImage: "mappin")
                        .font(.subheadline).foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    Text(friend.relationshipType)
                        .font(.caption).fontWeight(.medium)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Capsule())

                    Text(friend.closeness.rawValue)
                        .font(.caption).fontWeight(.medium)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Color.orange.opacity(0.12))
                        .foregroundStyle(.orange)
                        .clipShape(Capsule())
                }

                if let info = countryInfo.value {
                    Text(info.region)
                        .font(.caption).foregroundStyle(.secondary)
                    if let tz = info.timezone {
                        Text(tz)
                            .font(.caption2).foregroundStyle(Color(.tertiaryLabel))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Health Score Card

    private var healthScoreCard: some View {
        let score = friend.healthScore
        let color: Color = score >= 70 ? .green : score >= 40 ? .orange : .red
        let label = score >= 70 ? "Healthy" : score >= 40 ? "Needs attention" : "Falling behind"
        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 5)
                    .frame(width: 54, height: 54)
                Circle()
                    .trim(from: 0, to: CGFloat(score) / 100)
                    .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .frame(width: 54, height: 54)
                    .rotationEffect(.degrees(-90))
                Text("\(score)")
                    .font(.caption).fontWeight(.bold)
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Relationship Health")
                    .font(.caption).fontWeight(.semibold).foregroundStyle(.secondary)
                Text(label)
                    .font(.subheadline).fontWeight(.medium)
                    .foregroundStyle(color)
            }
            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Urgency Card

    private var urgencyCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(friend.lastContactLabel)
                    .font(.title3).fontWeight(.bold)
                    .foregroundStyle(friend.urgencyTier.color)
                Text(friend.urgencyTier.label)
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Circle()
                .fill(friend.urgencyTier.color.opacity(0.12))
                .frame(width: 52, height: 52)
                .overlay(
                    Image(systemName: friend.urgencyTier.icon)
                        .font(.title2)
                        .foregroundStyle(friend.urgencyTier.color)
                )
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Weather Card

    @ViewBuilder
    private var weatherCard: some View {
        switch weather {
        case .loading:
            loadingCard("Checking weather nearby...")

        case .loaded(let data):
            HStack(spacing: 16) {
                Image(systemName: data.symbolName)
                    .font(.system(size: 28))
                    .foregroundStyle(.orange)
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(data.temperature)°F near \(friend.city)")
                        .font(.subheadline).fontWeight(.semibold)
                    Text(data.description)
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

        case .failed:
            errorCard(icon: "cloud.slash", message: "Weather unavailable") {
                Task { await loadWeather() }
            }

        default:
            EmptyView()
        }
    }

    // MARK: - Holiday Card

    @ViewBuilder
    private var holidayCard: some View {
        if case .loaded(let list) = holidays, !list.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(list, id: \.name) { holiday in
                    HStack(spacing: 12) {
                        Text("🎊").font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(holiday.name)
                                .font(.subheadline).fontWeight(.semibold)
                            let days = holiday.daysUntil
                            Text(days == 0 ? "Today!" : days == 1 ? "Tomorrow" : "In \(days) days — good time to reach out")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Interaction History (Timeline)

    private var interactionHistory: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("History")
                .font(.headline)
                .padding(.bottom, 14)

            ForEach(Array(sortedInteractions.enumerated()), id: \.element.id) { index, interaction in
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.15))
                                .frame(width: 30, height: 30)
                            Image(systemName: interaction.type.icon)
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        if index < sortedInteractions.count - 1 {
                            Rectangle()
                                .fill(Color.orange.opacity(0.2))
                                .frame(width: 2)
                                .frame(minHeight: 16)
                                .padding(.vertical, 3)
                        }
                    }
                    .frame(width: 30)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(interaction.type.rawValue)
                                .font(.subheadline).fontWeight(.medium)
                            Spacer()
                            Text(interaction.date.formatted(.dateTime.month(.abbreviated).day().year()))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        if !interaction.note.isEmpty {
                            Text(interaction.note)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.bottom, index < sortedInteractions.count - 1 ? 16 : 0)
                }
                .contextMenu {
                    Button(role: .destructive) {
                        modelContext.delete(interaction)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Notes Card

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Notes", systemImage: "note.text")
                .font(.caption).fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Text(friend.notes)
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Utility Cards

    private func loadingCard(_ message: String) -> some View {
        HStack(spacing: 10) {
            ProgressView().tint(.orange)
            Text(message)
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func errorCard(icon: String, message: String, retry: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(.secondary)
            Text(message)
                .font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Button("Retry", action: retry)
                .font(.caption).tint(.orange)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Data Loading

    private func loadWeather() async {
        guard !friend.city.isEmpty else { return }
        weather = .loading
        do {
            if let coord = try await GeocodingService.shared.coordinate(for: friend.city) {
                weather = .loaded(try await WeatherService.weather(at: coord))
            } else {
                weather = .idle
            }
        } catch {
            weather = .failed(error)
        }
    }

    private func loadCountry() async {
        guard !friend.countryCode.isEmpty else { return }
        countryInfo = .loading
        do {
            countryInfo = .loaded(try await CountryService.shared.info(code: friend.countryCode))
        } catch {
            countryInfo = .idle
        }
    }

    private func loadHolidays() async {
        guard !friend.countryCode.isEmpty else { return }
        holidays = .loading
        do {
            let list = try await HolidayService.upcomingHolidays(countryCode: friend.countryCode, limit: 2)
            holidays = .loaded(list)
        } catch {
            holidays = .idle
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let friend = Friend(
        name: "Maya Johnson",
        closeness: .close,
        city: "San Francisco",
        countryCode: "US",
        birthday: Calendar.current.date(from: DateComponents(year: 1991, month: 4, day: 20))
    )
    container.mainContext.insert(friend)

    for (type, daysAgo, note) in [(InteractionType.hangout, 10, "Coffee at Blue Bottle"), (.call, 25, "Caught up for an hour"), (.text, 40, "")] {
        let interaction = Interaction(
            type: type,
            date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!,
            note: note
        )
        container.mainContext.insert(interaction)
        friend.interactions.append(interaction)
    }

    return NavigationStack {
        FriendDetailView(friend: friend)
    }
    .modelContainer(container)
}

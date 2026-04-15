import SwiftUI
import SwiftData

struct FriendDetailView: View {
    let friend: Friend

    @Environment(\.modelContext) private var modelContext
    @State private var showingLog = false
    @State private var weather: LoadingState<WeatherData> = .idle
    @State private var countryInfo: LoadingState<CountryInfo> = .idle

    private var sortedInteractions: [Interaction] {
        friend.interactions.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                profileHeader
                urgencyCard

                Button { showingLog = true } label: {
                    Label("Log Interaction", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                weatherCard

                if !friend.interactions.isEmpty {
                    interactionHistory
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(friend.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingLog) {
            LogInteractionView(friend: friend)
        }
        .task {
            async let w: () = loadWeather()
            async let c: () = loadCountry()
            await w
            await c
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 14) {
            ZStack {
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
                if let region = countryInfo.value?.region {
                    Text(region)
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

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

    @ViewBuilder
    private var weatherCard: some View {
        switch weather {
        case .loading:
            HStack(spacing: 10) {
                ProgressView().tint(.orange)
                Text("Checking weather nearby...")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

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
            HStack(spacing: 10) {
                Image(systemName: "cloud.slash")
                    .foregroundStyle(.secondary)
                Text("Weather unavailable")
                    .font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Button("Retry") { Task { await loadWeather() } }
                    .font(.caption).tint(.orange)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

        default:
            EmptyView()
        }
    }

    private var interactionHistory: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("History")
                .font(.headline)

            ForEach(sortedInteractions) { interaction in
                HStack(spacing: 12) {
                    Image(systemName: interaction.type.icon)
                        .foregroundStyle(.orange)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(interaction.type.rawValue)
                            .font(.subheadline).fontWeight(.medium)
                        if !interaction.note.isEmpty {
                            Text(interaction.note)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(interaction.date.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        modelContext.delete(interaction)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
    }

    private func loadWeather() async {
        guard !friend.city.isEmpty else { return }
        weather = .loading
        do {
            if let coord = try await GeocodingService.shared.coordinate(for: friend.city) {
                let data = try await WeatherService.weather(at: coord)
                weather = .loaded(data)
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
            let info = try await CountryService.shared.info(code: friend.countryCode)
            countryInfo = .loaded(info)
        } catch {
            countryInfo = .idle
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let friend = Friend(name: "Maya Johnson", closeness: .close, city: "San Francisco", countryCode: "US")
    container.mainContext.insert(friend)

    let interactions: [(InteractionType, Int, String)] = [
        (.hangout, 10, "Coffee at Blue Bottle"),
        (.call,    25, "Caught up for an hour"),
        (.text,    40, ""),
    ]
    for (type, daysAgo, note) in interactions {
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

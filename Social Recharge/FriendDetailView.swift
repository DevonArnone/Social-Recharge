//
//  FriendDetailView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/4/26.
//

import SwiftUI
import SwiftData

struct FriendDetailView: View {
    let friend: Friend

    @State private var showingLog = false
    @State private var weather: LoadingState<WeatherData> = .idle
    @State private var countryInfo: LoadingState<CountryInfo> = .idle

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                profileHeader
                urgencyCard
                weatherCard

                Button { showingLog = true } label: {
                    Label("Log Interaction", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if !friend.interactions.isEmpty {
                    // TODO: maybe add swipe to delete on these rows later
                    VStack(alignment: .leading, spacing: 10) {
                        Text("History")
                            .font(.headline)
                        ForEach(friend.interactions.sorted { $0.date > $1.date }) { interaction in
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
                        }
                    }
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
            await loadLiveData()
        }
    }

    // MARK: - Profile Header

    private var profileHeader: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(friend.urgencyTier.color, lineWidth: 3)
                    .frame(width: 98, height: 98)
                AvatarView(name: friend.name, photoURL: friend.photoURL, size: 90)
            }
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Text(friend.name)
                        .font(.title2).fontWeight(.bold)
                    if let flag = countryInfo.value?.flag {
                        Text(flag)
                            .font(.title2)
                    }
                }
                if let city = friend.city, !city.isEmpty {
                    Label(city, systemImage: "mappin")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Text(friend.closeness.rawValue)
                    .font(.caption).fontWeight(.medium)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Color.orange.opacity(0.12))
                    .foregroundStyle(.orange)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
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
                    Text("\(data.temperature)°F near \(friend.city ?? "them")")
                        .font(.subheadline).fontWeight(.semibold)
                    Text(data.description)
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

        default:
            EmptyView()
        }
    }

    // MARK: - Data loading

    private func loadLiveData() async {
        await loadWeather()
        await loadCountry()
    }

    private func loadWeather() async {
        guard let city = friend.city else { return }
        weather = .loading
        do {
            let parts = [city, friend.country].compactMap { $0 }
            let query = parts.joined(separator: ", ")
            if let coord = try await GeocodingService.shared.coordinate(for: query) {
                let data = try await WeatherService.weather(at: coord)
                weather = .loaded(data)
            } else {
                weather = .idle
            }
        } catch {
            print("Weather fetch failed for \(friend.name): \(error.localizedDescription)")
            weather = .idle
        }
    }

    private func loadCountry() async {
        guard let countryName = friend.country, !countryName.isEmpty else { return }
        countryInfo = .loading
        do {
            let info = try await CountryService.shared.info(for: countryName)
            countryInfo = .loaded(info)
        } catch {
            print("Country info fetch failed for \(countryName): \(error.localizedDescription)")
            countryInfo = .idle
        }
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)

    let friend = Friend(name: "Maya Johnson", closeness: .close, city: "San Francisco", country: "United States")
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

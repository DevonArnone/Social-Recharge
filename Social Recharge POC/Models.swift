//
//  Models.swift
//  Social Recharge POC
//
//  Created by Devon Arnone on 3/29/26.
//

import Combine
import Foundation

enum Category: String, Codable, CaseIterable, Identifiable {
    case friend = "Friend"
    case family = "Family"
    case work = "Work"
    case acquaintance = "Acquaintance"

    var id: Self { self }
}

enum InteractionType: String, Codable, CaseIterable, Identifiable {
    case hangout = "Hangout"
    case call = "Call"
    case text = "Text"
    case other = "Other"

    var id: Self { self }
}

enum Energy: String, Codable, CaseIterable, Identifiable {
    case recharged = "Recharged"
    case neutral = "Neutral"
    case drained = "Drained"

    var id: Self { self }
}

struct Person: Identifiable, Codable {
    let id: UUID
    var name: String
    var category: Category
    var notes: String

    init(
        id: UUID = UUID(),
        name: String,
        category: Category = .friend,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.notes = notes
    }

    var initials: String {
        let letters = name
            .split(separator: " ")
            .prefix(2)
            .compactMap(\.first)

        return letters.map(String.init).joined().uppercased()
    }

    var displayNotes: String? {
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

struct Interaction: Identifiable, Codable {
    let id: UUID
    let personID: UUID
    var date: Date
    var type: InteractionType
    var note: String
    var energy: Energy

    init(
        id: UUID = UUID(),
        personID: UUID,
        date: Date = .now,
        type: InteractionType = .text,
        note: String = "",
        energy: Energy = .neutral
    ) {
        self.id = id
        self.personID = personID
        self.date = date
        self.type = type
        self.note = note
        self.energy = energy
    }

    var displayNote: String? {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

final class AppData: ObservableObject {
    private struct StoredState: Codable {
        var people: [Person]
        var interactions: [Interaction]
    }

    @Published var people: [Person]
    @Published var interactions: [Interaction]

    private let persistChanges: Bool
    private var cancellables: Set<AnyCancellable> = []

    private static let storageKey = "social_recharge_poc_state"

    init(loadSampleIfEmpty: Bool = true) {
        if let stored = Self.loadStoredState() {
            let state = Self.shouldReplaceSeedState(stored) ? Self.sampleState : stored
            self.people = state.people
            self.interactions = state.interactions
            self.persistChanges = true
        } else if loadSampleIfEmpty {
            let sample = Self.sampleState
            self.people = sample.people
            self.interactions = sample.interactions
            self.persistChanges = true
        } else {
            self.people = []
            self.interactions = []
            self.persistChanges = true
        }

        bindPersistence()
    }

    private init(
        people: [Person],
        interactions: [Interaction],
        persistChanges: Bool
    ) {
        self.people = people
        self.interactions = interactions
        self.persistChanges = persistChanges

        bindPersistence()
    }

    var sortedPeople: [Person] {
        let lastHangoutDates = mostRecentHangoutDatesByPersonID

        return people.sorted { lhs, rhs in
            let lhsDate = lastHangoutDates[lhs.id]
            let rhsDate = lastHangoutDates[rhs.id]

            switch (lhsDate, rhsDate) {
            case let (lhsDate?, rhsDate?) where lhsDate != rhsDate:
                return lhsDate < rhsDate
            case (nil, _?):
                return true
            case (_?, nil):
                return false
            default:
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }
    }

    var recentInteractions: [Interaction] {
        interactions.sorted { $0.date > $1.date }
    }

    func addPerson(name: String, category: Category, notes: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        people.append(Person(name: trimmedName, category: category, notes: trimmedNotes))
    }

    func updateCategory(for personID: UUID, category: Category) {
        guard let index = people.firstIndex(where: { $0.id == personID }) else { return }
        people[index].category = category
    }

    func updateNotes(for personID: UUID, notes: String) {
        guard let index = people.firstIndex(where: { $0.id == personID }) else { return }
        guard people[index].notes != notes else { return }
        people[index].notes = notes
    }

    func deletePeople(at offsets: IndexSet, from orderedPeople: [Person]) {
        let ids = offsets.map { orderedPeople[$0].id }
        deletePeople(withIDs: ids)
    }

    func deletePeople(withIDs ids: [UUID]) {
        people.removeAll { ids.contains($0.id) }
        interactions.removeAll { ids.contains($0.personID) }
    }

    func person(for id: UUID) -> Person? {
        people.first { $0.id == id }
    }

    func lastHangoutDate(for personID: UUID) -> Date? {
        mostRecentHangoutDatesByPersonID[personID]
    }

    func logInteraction(
        for personID: UUID,
        type: InteractionType,
        note: String,
        energy: Energy,
        date: Date = .now
    ) {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        interactions.insert(
            Interaction(
                personID: personID,
                date: date,
                type: type,
                note: trimmedNote,
                energy: energy
            ),
            at: 0
        )
    }

    func logHangout(for personID: UUID, note: String = "", date: Date = .now) {
        logInteraction(
            for: personID,
            type: .hangout,
            note: note,
            energy: .neutral,
            date: date
        )
    }

    func interactions(for personID: UUID) -> [Interaction] {
        recentInteractions.filter { $0.personID == personID }
    }

    func hangouts(for personID: UUID) -> [Interaction] {
        recentInteractions.filter { interaction in
            interaction.personID == personID && interaction.type == .hangout
        }
    }

    static func activityDateText(for date: Date) -> String {
        if daysSince(date) == 0 {
            return date.formatted(date: .omitted, time: .shortened)
        }

        return date.formatted(date: .abbreviated, time: .shortened)
    }

    static var preview: AppData {
        let sample = sampleState
        return AppData(
            people: sample.people,
            interactions: sample.interactions,
            persistChanges: false
        )
    }

    private var mostRecentHangoutDatesByPersonID: [UUID: Date] {
        interactions.reduce(into: [:]) { datesByPersonID, interaction in
            guard interaction.type == .hangout else { return }

            if let current = datesByPersonID[interaction.personID], current >= interaction.date {
                return
            }

            datesByPersonID[interaction.personID] = interaction.date
        }
    }

    private func bindPersistence() {
        guard persistChanges else { return }

        Publishers.CombineLatest($people, $interactions)
            .dropFirst()
            .sink { people, interactions in
                let state = StoredState(people: people, interactions: interactions)
                Self.save(state)
            }
            .store(in: &cancellables)
    }

    private static func relativeDayText(for date: Date) -> String {
        let days = daysSince(date)

        switch days {
        case 0:
            return "Today"
        case 1:
            return "Yesterday"
        case 2...6:
            return "\(days)d ago"
        default:
            return date.formatted(date: .abbreviated, time: .omitted)
        }
    }

    private static func daysSince(_ date: Date) -> Int {
        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: .now)
        return calendar.dateComponents([.day], from: startDate, to: today).day ?? 0
    }

    private static func loadStoredState() -> StoredState? {
        let defaults = UserDefaults.standard

        guard let data = defaults.data(forKey: storageKey) else {
            return nil
        }

        return try? JSONDecoder().decode(StoredState.self, from: data)
    }

    private static func save(_ state: StoredState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private static func shouldReplaceSeedState(_ state: StoredState) -> Bool {
        let oldSeedNames: Set<String> = [
            "Maya Patel",
            "Ben Carter",
            "Nina Alvarez",
            "Theo Brooks",
            "Emma Chen"
        ]

        let currentSeedNames: Set<String> = [
            "Kunal",
            "Coleton",
            "Mathew"
        ]

        let storedNames = Set(state.people.map(\.name))

        return !storedNames.isEmpty
            && storedNames.isSubset(of: oldSeedNames)
            && storedNames != currentSeedNames
    }

    private static var sampleState: StoredState {
        let people = [
            Person(
                name: "Kunal",
                category: .friend,
                notes: "Easy to text for coffee or a quick walk."
            ),
            Person(
                name: "Coleton",
                category: .friend,
                notes: "Usually down for something casual after work."
            ),
            Person(
                name: "Irina",
                category: .friend,
                notes: "Best for grabbing dinner or a weekend hang."
            )
        ]

        let interactions = [
            Interaction(
                personID: people[0].id,
                date: Calendar.current.date(byAdding: .day, value: -2, to: .now) ?? .now,
                type: .hangout,
                note: "Grabbed coffee and caught up.",
                energy: .neutral
            ),
            Interaction(
                personID: people[1].id,
                date: Calendar.current.date(byAdding: .day, value: -5, to: .now) ?? .now,
                type: .hangout,
                note: "Met up after work for burgers.",
                energy: .neutral
            ),
            Interaction(
                personID: people[2].id,
                date: Calendar.current.date(byAdding: .day, value: -8, to: .now) ?? .now,
                type: .hangout,
                note: "Late dinner and talked for a while.",
                energy: .neutral
            )
        ]

        return StoredState(people: people, interactions: interactions)
    }
}

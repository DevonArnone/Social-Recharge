//
//  AddFriendView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/7/26.
//


import SwiftUI
import SwiftData
import PhotosUI

struct AddFriendView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var existing: Friend? = nil

    @State private var name = ""
    @State private var relationshipType = "Friend"
    @State private var closeness: ClosenessLevel = .regular
    @State private var city = ""
    @State private var countryCode = ""
    @State private var countryName = ""
    @State private var notes = ""
    @State private var lastContactDate: Date = .now
    @State private var hasLastContact = false
    @State private var birthday: Date = Calendar.current.date(byAdding: .year, value: -25, to: .now)!
    @State private var hasBirthday = false
    @State private var photoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingCountryPicker = false

    private let relationshipTypes = ["Friend", "Family", "Colleague"]

    private var isEditing: Bool { existing != nil }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            Form {
                photoSection
                basicInfoSection
                locationSection
                contactHistorySection
                birthdaySection
                notesSection
            }
            .navigationTitle(isEditing ? "Edit Friend" : "Add Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .disabled(trimmedName.isEmpty)
                }
            }
            .sheet(isPresented: $showingCountryPicker) {
                CountryPickerView(selectedCode: $countryCode, selectedName: $countryName)
            }
        }
        .onAppear { populateIfEditing() }
        .onChange(of: photoItem) { loadPhoto() }
    }

    private var photoSection: some View {
        Section {
            HStack {
                Spacer()
                ZStack(alignment: .bottomTrailing) {
                    Group {
                        if let data = photoData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Circle()
                                .fill(Color.orange.opacity(0.12))
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.orange.opacity(0.6))
                                )
                        }
                    }
                    .frame(width: 90, height: 90)
                    .clipShape(Circle())

                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 28, height: 28)
                            .overlay(
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white)
                            )
                    }
                    .offset(x: 2, y: 2)
                }
                Spacer()
            }
            .listRowBackground(Color.clear)
        }
    }

    private var basicInfoSection: some View {
        Section("About") {
            TextField("Name", text: $name)

            Picker("Relationship", selection: $relationshipType) {
                ForEach(relationshipTypes, id: \.self) { type in
                    Text(type).tag(type)
                }
            }

            Picker("Closeness", selection: $closeness) {
                ForEach(ClosenessLevel.allCases, id: \.self) {
                    Text($0.rawValue).tag($0)
                }
            }

            Text(closenessNote)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var locationSection: some View {
        Section("Location") {
            TextField("City", text: $city)

            Button {
                showingCountryPicker = true
            } label: {
                HStack {
                    Text("Country")
                        .foregroundStyle(.primary)
                    Spacer()
                    if !countryCode.isEmpty {
                        HStack(spacing: 6) {
                            Text(flagEmoji(for: countryCode))
                            Text(countryName)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("None")
                            .foregroundStyle(.secondary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(Color(.tertiaryLabel))
                }
            }
        }
    }

    private var contactHistorySection: some View {
        Section("Last Contacted") {
            Toggle("Set last contact date", isOn: $hasLastContact)
            if hasLastContact {
                DatePicker(
                    "Date",
                    selection: $lastContactDate,
                    in: ...Date.now,
                    displayedComponents: .date
                )
            }
        }
    }

    private var birthdaySection: some View {
        Section("Birthday") {
            Toggle("Add birthday", isOn: $hasBirthday)
            if hasBirthday {
                DatePicker("Birthday", selection: $birthday, displayedComponents: .date)
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextField("Anything to remember...", text: $notes, axis: .vertical)
                .lineLimit(3...6)
        }
    }

    private var closenessNote: String {
        switch closeness {
        case .close:   return "Weekly check-ins — \(closeness.dayThreshold)-day threshold"
        case .regular: return "Every couple weeks — \(closeness.dayThreshold)-day threshold"
        case .casual:  return "Monthly catch-ups — \(closeness.dayThreshold)-day threshold"
        }
    }

    private func flagEmoji(for code: String) -> String {
        guard code.count == 2 else { return "" }
        let base: UInt32 = 127397
        return code.uppercased().unicodeScalars.compactMap {
            Unicode.Scalar(base + $0.value).map(String.init)
        }.joined()
    }

    private func loadPhoto() {
        Task {
            guard let item = photoItem else { return }
            if let data = try? await item.loadTransferable(type: Data.self) {
                photoData = data
            }
        }
    }

    private func populateIfEditing() {
        guard let f = existing else { return }
        name = f.name
        relationshipType = f.relationshipType
        closeness = f.closeness
        city = f.city
        countryCode = f.countryCode
        notes = f.notes
        photoData = f.photoData
        if let override = f.lastContactOverride {
            hasLastContact = true
            lastContactDate = override
        }
        if let bday = f.birthday {
            hasBirthday = true
            birthday = bday
        }
    }

    private func save() {
        if let f = existing {
            f.name = trimmedName
            f.relationshipType = relationshipType
            f.closeness = closeness
            f.city = city.trimmingCharacters(in: .whitespaces)
            f.countryCode = countryCode
            f.notes = notes
            f.photoData = photoData
            f.lastContactOverride = hasLastContact ? lastContactDate : nil
            f.birthday = hasBirthday ? birthday : nil
        } else {
            let friend = Friend(
                name: trimmedName,
                relationshipType: relationshipType,
                closeness: closeness,
                city: city.trimmingCharacters(in: .whitespaces),
                countryCode: countryCode,
                notes: notes,
                photoData: photoData,
                lastContactOverride: hasLastContact ? lastContactDate : nil,
                birthday: hasBirthday ? birthday : nil
            )
            modelContext.insert(friend)
        }
        dismiss()
    }
}

struct CountryPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCode: String
    @Binding var selectedName: String
    @State private var search = ""

    private var filtered: [(code: String, name: String)] {
        let results = search.isEmpty ? countries : countries.filter {
            $0.name.localizedCaseInsensitiveContains(search)
        }
        return results
    }

    var body: some View {
        NavigationStack {
            List {
                if !selectedCode.isEmpty {
                    Button {
                        selectedCode = ""
                        selectedName = ""
                        dismiss()
                    } label: {
                        Text("None")
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(filtered, id: \.code) { country in
                    Button {
                        selectedCode = country.code
                        selectedName = country.name
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Text(flagEmoji(for: country.code))
                                .font(.title3)
                            Text(country.name)
                                .foregroundStyle(.primary)
                            Spacer()
                            if country.code == selectedCode {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Search countries")
            .navigationTitle("Country")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func flagEmoji(for code: String) -> String {
        guard code.count == 2 else { return "" }
        let base: UInt32 = 127397
        return code.uppercased().unicodeScalars.compactMap {
            Unicode.Scalar(base + $0.value).map(String.init)
        }.joined()
    }

    private let countries: [(code: String, name: String)] = [
        ("AU", "Australia"), ("AT", "Austria"), ("BE", "Belgium"), ("BR", "Brazil"),
        ("CA", "Canada"), ("CL", "Chile"), ("CN", "China"), ("CO", "Colombia"),
        ("HR", "Croatia"), ("CZ", "Czech Republic"), ("DK", "Denmark"), ("EG", "Egypt"),
        ("FI", "Finland"), ("FR", "France"), ("DE", "Germany"), ("GR", "Greece"),
        ("HK", "Hong Kong"), ("HU", "Hungary"), ("IN", "India"), ("ID", "Indonesia"),
        ("IE", "Ireland"), ("IL", "Israel"), ("IT", "Italy"), ("JP", "Japan"),
        ("KE", "Kenya"), ("MX", "Mexico"), ("NL", "Netherlands"), ("NZ", "New Zealand"),
        ("NG", "Nigeria"), ("NO", "Norway"), ("PK", "Pakistan"), ("PE", "Peru"),
        ("PH", "Philippines"), ("PL", "Poland"), ("PT", "Portugal"), ("RO", "Romania"),
        ("RU", "Russia"), ("SA", "Saudi Arabia"), ("ZA", "South Africa"), ("KR", "South Korea"),
        ("ES", "Spain"), ("SE", "Sweden"), ("CH", "Switzerland"), ("TW", "Taiwan"),
        ("TH", "Thailand"), ("TR", "Turkey"), ("UA", "Ukraine"), ("GB", "United Kingdom"),
        ("US", "United States"), ("VN", "Vietnam"),
    ]
}

#Preview {
    AddFriendView()
        .modelContainer(for: [Friend.self, Interaction.self], inMemory: true)
}

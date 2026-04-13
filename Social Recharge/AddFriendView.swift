//
//  AddFriendView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import SwiftUI
import SwiftData

struct AddFriendView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var closeness: ClosenessLevel = .good
    @State private var city = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    // TODO: add photo picker here
                    TextField("Friend's name", text: $name)
                }

                Section {
                    Picker("Closeness", selection: $closeness) {
                        ForEach(ClosenessLevel.allCases, id: \.self) {
                            Text($0.rawValue).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(closenessNote)
                        .font(.caption).foregroundStyle(.secondary)
                } header: {
                    Text("How close are you?")
                }

                Section("City (optional)") {
                    TextField("Where do they live?", text: $city)
                }
            }
            .navigationTitle("Add Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let friend = Friend(
                            name: trimmedName,
                            closeness: closeness,
                            city: city.isEmpty ? nil : city
                        )
                        modelContext.insert(friend)
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private var closenessNote: String {
        switch closeness {
        case .close:  return "Weekly check-ins expected (\(Int(closeness.decayDays)) days)"
        case .good:   return "Every couple weeks (\(Int(closeness.decayDays)) days)"
        case .casual: return "Monthly catch-ups are fine (\(Int(closeness.decayDays)) days)"
        }
    }
}

// MARK: - Preview

#Preview {
    AddFriendView()
        .modelContainer(for: [Friend.self, Interaction.self], inMemory: true)
}

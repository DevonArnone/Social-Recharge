//
//  SettingsView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/13/26.
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var prefs = AppPreferences.shared
    @State private var isResettingDemo = false

    var body: some View {
        NavigationStack {
            Form {
                goalSection
                dataSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var goalSection: some View {
        Section {
            Stepper(value: Binding(
                get: { prefs.weeklyInteractionGoal },
                set: { prefs.weeklyInteractionGoal = $0 }
            ), in: 1...20) {
                HStack {
                    Text("Weekly Goal")
                    Spacer()
                    Text("\(prefs.weeklyInteractionGoal) interactions")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Goal")
        } footer: {
            Text("Aim to reach out to \(prefs.weeklyInteractionGoal) friend\(prefs.weeklyInteractionGoal == 1 ? "" : "s") each week.")
        }
    }

    private var dataSection: some View {
        Section("Data") {
            Button {
                isResettingDemo = true
                Task {
                    try? DemoDataService.reset(in: modelContext)
                    await DemoDataService.seed(in: modelContext)
                    isResettingDemo = false
                }
            } label: {
                HStack(spacing: 8) {
                    if isResettingDemo {
                        ProgressView().controlSize(.small)
                    }
                    Text(isResettingDemo ? "Loading..." : "Reset Demo Data")
                        .foregroundStyle(isResettingDemo ? .secondary : .primary)
                        .foregroundColor(isResettingDemo ? nil : .orange)
                }
            }
            .disabled(isResettingDemo)
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [Friend.self, Interaction.self], inMemory: true)
}

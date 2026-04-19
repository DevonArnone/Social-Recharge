//
//  LogInteractionView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/6/26.
//

import SwiftUI
import SwiftData
import UIKit

struct LogInteractionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let friend: Friend

    @State private var selectedType: InteractionType = .text
    @State private var date: Date = .now
    @State private var note: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Type chips
                VStack(alignment: .leading, spacing: 12) {
                    Text("How did you connect?")
                        .font(.headline)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(InteractionType.allCases, id: \.self) { type in
                            TypeChip(type: type, isSelected: selectedType == type) {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                selectedType = type
                            }
                        }
                    }
                }

                // Date
                VStack(alignment: .leading, spacing: 8) {
                    Text("When?")
                        .font(.headline)
                    DatePicker("", selection: $date, in: ...Date.now, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Note
                VStack(alignment: .leading, spacing: 8) {
                    Text("Note (optional)")
                        .font(.headline)
                    TextField("What did you talk about?", text: $note, axis: .vertical)
                        .lineLimit(3...5)
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Spacer()

                Button {
                    let interaction = Interaction(type: selectedType, date: date, note: note)
                    modelContext.insert(interaction)
                    friend.interactions.append(interaction)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    dismiss()
                } label: {
                    Text("Save")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Log with \(friend.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct TypeChip: View {
    let type: InteractionType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: type.icon)
                Text(type.rawValue)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? Color.orange : Color(.secondarySystemGroupedBackground))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.clear : Color(.separator), lineWidth: 1)
            )
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Friend.self, Interaction.self, configurations: config)
    let friend = Friend(name: "Alex Chen", closeness: .close)
    container.mainContext.insert(friend)

    return LogInteractionView(friend: friend)
        .modelContainer(container)
}

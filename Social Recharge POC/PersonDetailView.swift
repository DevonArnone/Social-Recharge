import SwiftUI

struct PersonDetailView: View {
    @ObservedObject var data: AppData
    let personID: UUID
    @State private var hangoutDate = Date()
    @State private var hangoutNote = ""
    @State private var notesDraft = ""
    @FocusState private var quickNoteFocused: Bool

    private var person: Person? {
        data.person(for: personID)
    }

    private var hangoutHistory: [Interaction] {
        data.hangouts(for: personID)
    }

    var body: some View {
        ZStack {
            RechargeTheme.canvas
                .ignoresSafeArea()

            if let person {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        profileHeader(for: person)
                        quickNoteSection
                        logHangoutSection(for: person)
                        historySection
                    }
                    .frame(maxWidth: RechargeTheme.maxContentWidth)
                    .padding(.horizontal, RechargeTheme.pagePadding)
                    .padding(.top, 18)
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(person.name)
                .navigationBarTitleDisplayMode(.inline)
                .onAppear {
                    syncNotesDraft(with: person.notes, force: true)
                }
                .onChange(of: person.notes) { _, newValue in
                    syncNotesDraft(with: newValue)
                }
                .onDisappear {
                    persistNotesDraft()
                }
            } else {
                ContentUnavailableView(
                    "Person missing",
                    systemImage: "person.crop.circle.badge.exclamationmark",
                    description: Text("This entry may have been deleted.")
                )
                .foregroundStyle(RechargeTheme.ink)
            }
        }
        .toolbarBackground(RechargeTheme.canvas, for: .navigationBar)
        .tint(RechargeTheme.accent)
    }

    private func profileHeader(for person: Person) -> some View {
        HStack(spacing: 18) {
            InitialsBadge(person: person, size: 72)

            VStack(alignment: .leading, spacing: 7) {
                Text(person.name)
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .foregroundStyle(RechargeTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Label(person.category.rawValue, systemImage: person.category.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(person.category.themeColor)

                Text(lastHangoutText(for: person))
                    .font(.subheadline)
                    .foregroundStyle(RechargeTheme.secondaryInk)
            }

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var quickNoteSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionTitle(text: "Keep in mind")

            EditorialPanel {
                TextField(
                    "A short reminder about this person",
                    text: $notesDraft,
                    axis: .vertical
                )
                .lineLimit(3...6)
                .textFieldStyle(.plain)
                .font(.body)
                .foregroundStyle(RechargeTheme.ink)
                .focused($quickNoteFocused)
                .onChange(of: quickNoteFocused) { _, isFocused in
                    if !isFocused {
                        persistNotesDraft()
                    }
                }

                Text("Saved automatically when you leave the field.")
                    .font(.caption)
                    .foregroundStyle(RechargeTheme.secondaryInk)
                    .padding(.top, 10)
            }
        }
    }

    private func logHangoutSection(for person: Person) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionTitle(text: "Log time together")

            EditorialPanel {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Label("When", systemImage: "calendar")
                            .font(.body.weight(.medium))
                            .foregroundStyle(RechargeTheme.ink)

                        Spacer()

                        DatePicker(
                            "When was it?",
                            selection: $hangoutDate,
                            displayedComponents: .date
                        )
                        .labelsHidden()
                    }

                    Divider()
                        .overlay(RechargeTheme.rule)

                    TextField(
                        "Coffee, a walk, a long phone call…",
                        text: $hangoutNote,
                        axis: .vertical
                    )
                    .lineLimit(3...5)
                    .font(.body)
                    .foregroundStyle(RechargeTheme.ink)
                    .padding(14)
                    .background(RechargeTheme.field, in: RoundedRectangle(cornerRadius: 12))

                    Button {
                        data.logHangout(
                            for: person.id,
                            note: hangoutNote,
                            date: hangoutDate
                        )
                        hangoutDate = Date()
                        hangoutNote = ""
                    } label: {
                        Label("Log hangout", systemImage: "checkmark")
                    }
                    .buttonStyle(RechargePrimaryButtonStyle())
                }
            }
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                EditorialSectionTitle(text: "Recent hangouts")

                if !hangoutHistory.isEmpty {
                    Text("\(hangoutHistory.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(RechargeTheme.secondaryInk)
                        .accessibilityLabel("\(hangoutHistory.count) hangouts")
                }
            }

            EditorialPanel {
                if hangoutHistory.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Nothing logged yet")
                            .font(.headline)
                            .foregroundStyle(RechargeTheme.ink)

                        Text("When you spend time together, the first entry will show up here.")
                            .font(.body)
                            .foregroundStyle(RechargeTheme.secondaryInk)
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(hangoutHistory.prefix(6).enumerated()), id: \.element.id) { index, interaction in
                            HangoutHistoryRow(interaction: interaction)

                            if index < min(hangoutHistory.count, 6) - 1 {
                                Divider()
                                    .overlay(RechargeTheme.rule)
                                    .padding(.leading, 32)
                            }
                        }
                    }
                }
            }
        }
    }

    private func lastHangoutText(for person: Person) -> String {
        guard let date = data.lastHangoutDate(for: person.id) else {
            return "No hangout logged yet"
        }

        return "Last together \(date.formatted(date: .long, time: .omitted))"
    }

    private func syncNotesDraft(with notes: String, force: Bool = false) {
        guard force || !quickNoteFocused else { return }
        guard force || notesDraft != notes else { return }
        notesDraft = notes
    }

    private func persistNotesDraft() {
        data.updateNotes(for: personID, notes: notesDraft)
    }
}

private struct HangoutHistoryRow: View {
    let interaction: Interaction

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Circle()
                .fill(RechargeTheme.accent)
                .frame(width: 9, height: 9)
                .padding(.top, 6)
                .frame(width: 18)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text(interaction.date.formatted(date: .long, time: .omitted))
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(RechargeTheme.secondaryInk)

                Text(interaction.displayNote ?? "Time together")
                    .font(.body)
                    .foregroundStyle(RechargeTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

struct PersonDetailView_Previews: PreviewProvider {
    static let previewData = AppData.preview

    static var previews: some View {
        Group {
            NavigationStack {
                PersonDetailView(
                    data: previewData,
                    personID: previewData.people[0].id
                )
            }
            .previewDisplayName("Light")

            NavigationStack {
                PersonDetailView(
                    data: previewData,
                    personID: previewData.people[0].id
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Dark")
        }
    }
}

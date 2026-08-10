import SwiftUI

struct ContentView: View {
    @ObservedObject var data: AppData
    @State private var showingAddPerson = false

    init(data: AppData, initiallyShowingAddPerson: Bool = false) {
        self.data = data
        _showingAddPerson = State(initialValue: initiallyShowingAddPerson)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                RechargeTheme.canvas
                    .ignoresSafeArea()

                List {
                    introductionSection

                    if data.people.isEmpty {
                        emptyStateSection
                    } else {
                        peopleSection
                    }
                }
                .frame(maxWidth: RechargeTheme.maxContentWidth)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .listSectionSpacing(18)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddPerson = true
                    } label: {
                        Label("Add", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RechargeTheme.accent)
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel("Add person")
                }
            }
            .toolbarBackground(RechargeTheme.canvas, for: .navigationBar)
            .tint(RechargeTheme.accent)
            .sheet(isPresented: $showingAddPerson) {
                AddPersonSheet(data: data)
            }
        }
    }

    private var introductionSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("SOCIAL RECHARGE")
                    .font(.caption.weight(.bold))
                    .tracking(1.8)
                    .foregroundStyle(RechargeTheme.accent)

                Text("A small list for the people you mean to see.")
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .foregroundStyle(RechargeTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Text("The people waiting longest are kept near the top—no streaks, scores, or guilt attached.")
                    .font(.body)
                    .foregroundStyle(RechargeTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 14)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .listRowInsets(
                EdgeInsets(
                    top: 0,
                    leading: RechargeTheme.pagePadding,
                    bottom: 0,
                    trailing: RechargeTheme.pagePadding
                )
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private var peopleSection: some View {
        Section {
            ForEach(data.sortedPeople) { person in
                NavigationLink {
                    PersonDetailView(data: data, personID: person.id)
                } label: {
                    PersonRow(
                        person: person,
                        lastHangoutDate: data.lastHangoutDate(for: person.id)
                    )
                }
                .listRowInsets(
                    EdgeInsets(
                        top: 14,
                        leading: RechargeTheme.pagePadding,
                        bottom: 14,
                        trailing: RechargeTheme.pagePadding
                    )
                )
                .listRowBackground(RechargeTheme.surface)
                .listRowSeparatorTint(RechargeTheme.rule)
            }
            .onDelete { offsets in
                data.deletePeople(at: offsets, from: data.sortedPeople)
            }
        } header: {
            HStack(alignment: .firstTextBaseline) {
                Text("Who to reach out to")
                    .font(.headline)
                    .textCase(nil)
                    .foregroundStyle(RechargeTheme.ink)

                Spacer()

                Text("\(data.people.count)")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(RechargeTheme.secondaryInk)
                    .accessibilityLabel("\(data.people.count) people")
            }
            .padding(.horizontal, 4)
        }
    }

    private var emptyStateSection: some View {
        Section {
            EditorialPanel {
                VStack(alignment: .leading, spacing: 14) {
                    Image(systemName: "person.2")
                        .font(.title2)
                        .foregroundStyle(RechargeTheme.accent)
                        .accessibilityHidden(true)

                    Text("Start with one person")
                        .font(.system(.title2, design: .serif, weight: .semibold))
                        .foregroundStyle(RechargeTheme.ink)

                    Text("Add someone you would genuinely like to make time for. A short note is enough.")
                        .font(.body)
                        .foregroundStyle(RechargeTheme.secondaryInk)

                    Button("Add your first person") {
                        showingAddPerson = true
                    }
                    .buttonStyle(RechargePrimaryButtonStyle())
                    .padding(.top, 4)
                }
            }
            .listRowInsets(
                EdgeInsets(
                    top: 0,
                    leading: RechargeTheme.pagePadding,
                    bottom: 0,
                    trailing: RechargeTheme.pagePadding
                )
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }
}

private struct PersonRow: View {
    let person: Person
    let lastHangoutDate: Date?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            InitialsBadge(person: person)

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(person.name)
                        .font(.headline)
                        .foregroundStyle(RechargeTheme.ink)
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    Text(lastHangoutSummary)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(RechargeTheme.secondaryInk)
                        .lineLimit(1)
                }

                Label(person.category.rawValue, systemImage: person.category.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(person.category.themeColor)

                if let notes = person.displayNotes {
                    Text(notes)
                        .font(.subheadline)
                        .foregroundStyle(RechargeTheme.secondaryInk)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var lastHangoutSummary: String {
        guard let lastHangoutDate else {
            return "Not yet"
        }

        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: lastHangoutDate)
        let today = calendar.startOfDay(for: .now)
        let days = calendar.dateComponents([.day], from: startDate, to: today).day ?? 0

        switch days {
        case ...0:
            return "Today"
        case 1:
            return "Yesterday"
        case 2...13:
            return "\(days)d ago"
        default:
            return lastHangoutDate.formatted(date: .abbreviated, time: .omitted)
        }
    }

    private var accessibilitySummary: String {
        let notes = person.displayNotes.map { ". \($0)" } ?? ""
        return "\(person.name), \(person.category.rawValue). Last hangout: \(lastHangoutSummary)\(notes)"
    }
}

struct AddPersonSheet: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var data: AppData
    @State private var name = ""
    @State private var category: Category = .friend
    @State private var notes = ""
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                RechargeTheme.canvas
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Someone worth making time for.")
                                .font(.system(.title2, design: .serif, weight: .semibold))
                                .foregroundStyle(RechargeTheme.ink)

                            Text("Keep it simple. You can add or change the reminder later.")
                                .font(.body)
                                .foregroundStyle(RechargeTheme.secondaryInk)
                        }

                        EditorialPanel {
                            VStack(alignment: .leading, spacing: 18) {
                                VStack(alignment: .leading, spacing: 8) {
                                    EditorialSectionTitle(text: "Name")

                                    TextField("Their name", text: $name)
                                        .textInputAutocapitalization(.words)
                                        .submitLabel(.done)
                                        .focused($nameFieldFocused)
                                        .font(.body)
                                        .foregroundStyle(RechargeTheme.ink)
                                        .padding(.horizontal, 14)
                                        .frame(minHeight: 50)
                                        .background(RechargeTheme.field, in: RoundedRectangle(cornerRadius: 12))
                                }

                                Divider()
                                    .overlay(RechargeTheme.rule)

                                VStack(alignment: .leading, spacing: 8) {
                                    EditorialSectionTitle(text: "Relationship")

                                    Picker("Relationship", selection: $category) {
                                        ForEach(Category.allCases) { category in
                                            Label(category.rawValue, systemImage: category.systemImage)
                                                .tag(category)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(category.themeColor)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }

                        EditorialPanel {
                            VStack(alignment: .leading, spacing: 8) {
                                EditorialSectionTitle(text: "A small reminder")

                                TextField(
                                    "How you know them, or an easy way to reach out",
                                    text: $notes,
                                    axis: .vertical
                                )
                                .lineLimit(4...7)
                                .font(.body)
                                .foregroundStyle(RechargeTheme.ink)
                                .padding(14)
                                .background(RechargeTheme.field, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .frame(maxWidth: RechargeTheme.maxContentWidth)
                    .padding(.horizontal, RechargeTheme.pagePadding)
                    .padding(.top, 16)
                    .padding(.bottom, 110)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Add someone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(RechargeTheme.secondaryInk)
                    .frame(minHeight: 44)
                }
            }
            .toolbarBackground(RechargeTheme.canvas, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                Button("Add to my list") {
                    savePerson()
                }
                .buttonStyle(RechargePrimaryButtonStyle())
                .disabled(trimmedName.isEmpty)
                .padding(.horizontal, RechargeTheme.pagePadding)
                .padding(.vertical, 12)
                .frame(maxWidth: RechargeTheme.maxContentWidth)
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
            .task {
#if DEBUG
                guard !ProcessInfo.processInfo.arguments.contains("--readme-add") else { return }
#endif
                nameFieldFocused = true
            }
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func savePerson() {
        data.addPerson(name: name, category: category, notes: notes)
        dismiss()
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ContentView(data: .preview)
                .previewDisplayName("Populated")

            ContentView(data: AppData(loadSampleIfEmpty: false))
                .preferredColorScheme(.dark)
                .previewDisplayName("Empty · Dark")
        }
    }
}

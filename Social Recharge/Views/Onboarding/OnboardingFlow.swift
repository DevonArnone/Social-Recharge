//
//  OnboardingFlow.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/14/26.
//


import SwiftUI
import SwiftData

struct OnboardingFlow: View {
    @Environment(\.modelContext) private var modelContext
    @State private var step = 0
    @State private var isLoadingDemo = false

    var body: some View {
        switch step {
        case 0: valuePropScreen
        default: startChoiceScreen
        }
    }

    private var valuePropScreen: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(spacing: 28) {
                ZStack {
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .stroke(
                                i == 0 ? Color.red : i == 1 ? Color.orange : Color.green,
                                lineWidth: 3
                            )
                            .frame(width: 80 + CGFloat(i * 22), height: 80 + CGFloat(i * 22))
                            .opacity(0.6 - Double(i) * 0.15)
                    }
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.orange)
                }
                .frame(height: 130)

                VStack(spacing: 12) {
                    Text("Stay connected with the people who matter.")
                        .font(.title).fontWeight(.bold)
                        .multilineTextAlignment(.center)

                    Text("Know who needs you. Never let friendships drift.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
            }
            Spacer()
            Spacer()
            Button {
                withAnimation { step = 1 }
            } label: {
                Text("Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 48)
        }
        .padding(.horizontal, 24)
    }

    private var startChoiceScreen: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(spacing: 28) {
                VStack(spacing: 10) {
                    Text("How do you want to start?")
                        .font(.title2).fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    Text("You can always add real contacts later.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 14) {
                    Button {
                        Task { await loadDemo() }
                    } label: {
                        HStack(spacing: 12) {
                            if isLoadingDemo {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "sparkles")
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Load Demo Data")
                                    .font(.headline)
                                Text("See how the app works with sample friends")
                                    .font(.caption)
                                    .opacity(0.8)
                            }
                            Spacer()
                        }
                        .padding()
                        .background(Color.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(isLoadingDemo)

                    Button {
                        finishOnboarding()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "person.badge.plus")
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Start Fresh")
                                    .font(.headline)
                                Text("Add your own friends and contacts")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .foregroundStyle(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(.separator), lineWidth: 1)
                        )
                    }
                }
            }
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    private func loadDemo() async {
        isLoadingDemo = true
        await DemoDataService.seed(in: modelContext)
        isLoadingDemo = false
        finishOnboarding()
    }

    private func finishOnboarding() {
        AppPreferences.shared.hasCompletedOnboarding = true
    }
}

#Preview {
    OnboardingFlow()
        .modelContainer(for: [Friend.self, Interaction.self], inMemory: true)
}

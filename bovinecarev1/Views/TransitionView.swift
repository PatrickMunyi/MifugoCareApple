// MifugoCare — TransitionView.swift
// Final onboarding step: rename the practice animal, record a baseline, confirm
// the vaccination schedule, ask for location (skippable) and create the farm.
// Klaxon Digital · December 2026

import SwiftUI

struct TransitionView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared
    @EnvironmentObject var vm: AppViewModel

    @State private var farmName = ""
    @State private var ownerName = ""
    @State private var animalName = ""
    @State private var breed = ""
    @State private var stage: AnimalStage = .production
    @State private var location = ""
    @State private var baselineWeight = ""
    @State private var vaccinationConfirmed = true
    @State private var saving = false

    private var focusAnimal: Animal? { vm.animals.first }

    private var canSave: Bool {
        !farmName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !animalName.trimmingCharacters(in: .whitespaces).isEmpty &&
        coordinator.selections.locationConsent != .notAsked &&
        !saving
    }

    var body: some View {
        OnboardingPage(
            title: "Start your own farm",
            subtitle: "The practice ground becomes your farm. Rename the animal, record your own baseline, and choose whether to share your location.",
            percent: 100,
            onBack: { coordinator.backToReadiness() }
        ) {
            section("Your farm") {
                TextField("Farm name", text: $farmName)
                    .textFieldStyle(.roundedBorder)
                TextField("Your name (optional)", text: $ownerName)
                    .textFieldStyle(.roundedBorder)
            }

            section("Your first animal") {
                TextField("Animal name", text: $animalName)
                    .textFieldStyle(.roundedBorder)
                TextField("Breed", text: $breed)
                    .textFieldStyle(.roundedBorder)
                Picker("Stage", selection: $stage) {
                    ForEach(AnimalStage.allCases) { s in
                        Text(s.displayName).tag(s)
                    }
                }
                .pickerStyle(.menu)
                TextField("Location (e.g. Shed A)", text: $location)
                    .textFieldStyle(.roundedBorder)
            }

            section("Your baseline") {
                TextField("Weight in kg", text: $baselineWeight)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                Text("You can add body condition and a photo later.")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondaryText)
            }

            section("Health calendar") {
                Toggle("Confirm the next vaccination schedule", isOn: $vaccinationConfirmed)
                    .tint(Theme.green)
                    .font(.system(size: 14))
            }

            section("Location") {
                Text("Used for regional schedules, local prices and nearby agrovets. Never background tracking, never shared.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)

                HStack(spacing: 8) {
                    consentButton("Allow location", value: .granted)
                    consentButton("Skip for now", value: .declined)
                }

                if coordinator.selections.locationConsent == .declined {
                    Label("National defaults will be used. You can allow this later in Profile.", systemImage: "info.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.secondaryText)
                } else if coordinator.selections.locationConsent == .notAsked {
                    Text("Choose allow or skip to continue.")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.amber)
                }
            }

            Button {
                finish()
            } label: {
                Text(saving ? "Creating your farm…" : "Create my farm")
                    .frame(maxWidth: .infinity)
            }
            .accessibleButton()
            .disabled(!canSave)

            Text("Day 1 begins. The sample banner disappears and your four onboarding badges stay in your profile.")
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondaryText)
        }
        .onAppear(perform: prefill)
        .onChange(of: vm.animals.count) { _, _ in prefill() }
    }

    // MARK: - Pieces

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.primaryText)
            content()
        }
        .padding(14)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }

    private func consentButton(_ title: String, value: ConsentChoice) -> some View {
        Button {
            coordinator.setLocationConsent(value)
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(coordinator.selections.locationConsent == value
                            ? Theme.green.opacity(0.15)
                            : Theme.elevatedBackground)
                .foregroundStyle(coordinator.selections.locationConsent == value
                                 ? Theme.green : Theme.secondaryText)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Prefill / finish

    private func prefill() {
        if farmName.isEmpty { farmName = vm.farms.first?.name ?? "My Farm" }
        if ownerName.isEmpty { ownerName = vm.userName }
        if let animal = focusAnimal {
            if animalName.isEmpty { animalName = animal.name }
            if breed.isEmpty { breed = animal.breed }
            if location.isEmpty { location = animal.location }
            if animalName == animal.name { stage = animal.stage }
        }
        if baselineWeight.isEmpty,
           let latest = vm.latestWeight(for: focusAnimal?.id ?? "") {
            baselineWeight = String(format: "%.1f", latest.weightKg)
        }
    }

    private func finish() {
        guard canSave else { return }
        saving = true
        let edits = DemoTransitionService.Edits(
            farmName: farmName.trimmingCharacters(in: .whitespaces),
            ownerName: ownerName.trimmingCharacters(in: .whitespaces),
            animalName: animalName.trimmingCharacters(in: .whitespaces),
            breed: breed.trimmingCharacters(in: .whitespaces),
            stage: stage,
            location: location.trimmingCharacters(in: .whitespaces),
            baselineWeight: Double(baselineWeight),
            vaccinationConfirmed: vaccinationConfirmed
        )
        _ = DemoTransitionService.promote(edits)
        coordinator.finishTransition()
        vm.reload()
        saving = false
    }
}

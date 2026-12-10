// MifugoCare — OnboardingCoordinator.swift
// v3.4 practice-ground onboarding state machine.
// Klaxon Digital · December 2026

import SwiftUI
import Combine

@MainActor
final class OnboardingCoordinator: ObservableObject {
    static let shared = OnboardingCoordinator()

    @Published var step: OnboardingStep
    @Published var selections: OnboardingSelections

    private let defaults = UserDefaults.standard
    private let stateKey = "onboarding.state.v3"
    private let legacyStepKey = "onboarding.step"
    private let legacyModeKey = "onboarding.mode"

    private init() {
        if let data = UserDefaults.standard.data(forKey: stateKey),
           let state = try? JSONDecoder().decode(PersistedOnboardingState.self, from: data) {
            self.step = state.step
            self.selections = state.selections
        } else {
            let legacyStep = UserDefaults.standard.string(forKey: legacyStepKey) ?? ""
            self.step = OnboardingStep.migrated(legacyStep)
            self.selections = OnboardingSelections()
        }
    }

    // MARK: - Derived

    var isOnboardingComplete: Bool { step == .completed }
    var progress: Double { selections.progress }
    var completedCount: Int { selections.completedCount }
    var isReadyForLoop: Bool { selections.isReadyForLoop }

    var isCommercialFallback: Bool {
        selections.band == .commercial || selections.commercialFallback
    }

    // MARK: - Flow

    func getStarted() {
        step = .animal
        persist()
    }

    func selectSpecies(_ species: FarmerSpecies) {
        selections.species = species
        selections.activity = species.activities.first
        step = .activity
        persist()
    }

    func selectActivity(_ activity: FarmerActivity) {
        selections.activity = activity
        step = .sizeBand
        persist()
    }

    func setBand(_ band: SizeBand) {
        selections.band = band
        selections.commercialFallback = (band == .commercial)
        persist()
    }

    func confirmBand() {
        guard let band = selections.band else { return }
        step = (band == .commercial) ? .commercialFallback : .anchorIntent
        persist()
    }

    func setAnimalCount(_ count: Int) {
        guard let species = selections.species else { return }
        selections.band = SizeBand.from(count: count, species: species)
        selections.commercialFallback = (selections.band == .commercial)
        persist()
    }

    func selectAnchor(_ anchor: AnchorIntent) {
        selections.anchor = anchor
        step = .demoIntro
        persist()
    }

    func beginDemo() {
        guard selections.species != nil,
              selections.activity != nil,
              selections.band != nil else {
            step = .animal
            persist()
            return
        }
        step = .demo
        DataStore.shared.activateDemoMode()
        DemoScenarioSeeder.seedIfNeeded(selections)
        persist()
    }

    /// Records a practice. Returns the badge only the first time it is earned.
    @discardableResult
    func completePractice(_ practice: PracticeID) -> BadgeAward? {
        guard !selections.completedPractices.contains(practice) else { return nil }
        selections.completedPractices.append(practice)
        let award = RewardsStore.shared.award(practice.badge, sourcePractice: practice)
        if practice == .baseline {
            RewardsStore.shared.awardToken(
                1,
                reason: "Baseline recorded on the practice ground",
                idempotencyKey: "onboarding.baseline.v1"
            )
        }
        persist()
        return award
    }

    func continueToLoop() {
        guard isReadyForLoop else { return }
        step = .loop
        persist()
    }

    func continueToReadiness() {
        step = .readiness
        persist()
    }

    func chooseStartFarm() {
        step = .prerequisites
        persist()
    }

    func keepExploring() {
        step = .demo
        persist()
    }

    func chooseChallenge(_ challenge: ChallengeChoice) {
        selections.challenge = challenge
        persist()
    }

    func choosePrerequisitesReady() {
        step = .transition
        persist()
    }

    func backToReadiness() {
        step = .readiness
        persist()
    }

    func setPhotoConsent(_ choice: ConsentChoice) {
        selections.photoConsent = choice
        selections.photoGranted = (choice == .granted)
        persist()
    }

    func setLocationConsent(_ choice: ConsentChoice) {
        selections.locationConsent = choice
        persist()
    }

    func finishTransition() {
        step = .completed
        persist()
    }

    func enterCommercialFallback() {
        selections.commercialFallback = true
        step = .commercialFallback
        DataStore.shared.activateDemoMode()
        DemoScenarioSeeder.seedIfNeeded(selections)
        persist()
    }

    func exploreCommercialFarm() {
        if !DataStore.shared.isDemoMode {
            DataStore.shared.activateDemoMode()
        }
        DemoScenarioSeeder.seedIfNeeded(selections)
        step = .demo
        persist()
    }

    // MARK: - Back navigation

    func backToAnimal() {
        step = .animal
        persist()
    }

    func backToActivity() {
        step = .activity
        persist()
    }

    func backToBand() {
        step = .sizeBand
        persist()
    }

    func backToAnchor() {
        step = .anchorIntent
        persist()
    }

    // MARK: - Compatibility with the previous onboarding

    func returnToLiveWithExistingFarm() {
        step = .completed
        persist()
    }

    /// Called when an existing demo user chooses to start a real farm but no
    /// real farm exists yet. Restart the new practice-ground onboarding.
    func jumpToFarmCreation() {
        selections = OnboardingSelections()
        step = .welcome
        persist()
    }

    func recoverInterruptedFarmSetup(hasRealFarm: Bool) {
        guard hasRealFarm else { return }
        switch step {
        case .welcome, .animal, .activity, .sizeBand, .anchorIntent, .demoIntro:
            step = .completed
            persist()
        default:
            break
        }
    }

    func resetOnboarding(clearRewards: Bool = false) {
        selections = OnboardingSelections()
        step = .welcome
        defaults.removeObject(forKey: stateKey)
        defaults.removeObject(forKey: legacyStepKey)
        defaults.removeObject(forKey: legacyModeKey)
        if clearRewards { RewardsStore.shared.reset() }
        persist()
    }

    // MARK: - Persistence

    private func persist() {
        let state = PersistedOnboardingState(step: step, selections: selections)
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: stateKey)
        }
        defaults.set(step.rawValue, forKey: legacyStepKey)
    }
}

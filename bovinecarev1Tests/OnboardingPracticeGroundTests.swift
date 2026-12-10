// MifugoCare — OnboardingPracticeGroundTests.swift
// Regression coverage for the v3.4 practice ground: scenario seeding, the four
// practices, badges and the Sifa balance.
// Klaxon Digital · December 2026

import Testing
import Foundation
@testable import bovinecarev1

@Suite("Onboarding practice ground", .serialized)
@MainActor
struct OnboardingPracticeGroundTests {

    @Test("Dairy scenario seeds a complete practice ground")
    func dairyScenarioSeeds() async throws {
        let coordinator = OnboardingCoordinator.shared
        coordinator.resetOnboarding(clearRewards: true)
        DemoDataStore.shared.reset()
        coordinator.getStarted()
        coordinator.selectSpecies(.cattle)
        coordinator.selectActivity(.dairy)
        coordinator.setBand(.small)
        coordinator.beginDemo()

        let store = DemoDataStore.shared
        #expect(store.loadAnimals().count == 3)
        #expect(store.loadSupplies().count == 5)

        let types = store.loadTaskTypes()
        let tasks = store.loadTasks()
        let categories = Set(tasks.compactMap { task in
            types.first { $0.id == task.taskTypeId }?.category
        })
        #expect(categories.contains(.feeding))
        #expect(categories.contains(.weighing))
        #expect(categories.contains(.welfare))
        #expect(categories.contains(.vaccination))

        coordinator.resetOnboarding(clearRewards: true)
        DataStore.shared.deactivateDemoMode()
    }

    @Test("Completing the four practices marks the farmer ready")
    func fourPracticesMakeReady() async throws {
        let coordinator = OnboardingCoordinator.shared
        coordinator.resetOnboarding(clearRewards: true)
        DemoDataStore.shared.reset()
        coordinator.getStarted()
        coordinator.selectSpecies(.cattle)
        coordinator.selectActivity(.dairy)
        coordinator.setBand(.small)
        coordinator.beginDemo()

        let vm = AppViewModel()
        vm.reload()

        let types = vm.taskTypes
        func firstTask(_ category: TaskCategory) -> CareTask? {
            vm.tasks.first { task in
                types.first { $0.id == task.taskTypeId }?.category == category
                    && task.status != .completed
            }
        }

        if let feeding = firstTask(.feeding) {
            let result = vm.completeTask(feeding, supplyQty: 2)
            if case .failure(let error) = result {
                Issue.record("Feeding failed: \(error)")
            }
            coordinator.completePractice(.feeding)
        } else {
            Issue.record("Missing feeding practice task")
        }

        if let baseline = firstTask(.weighing) {
            vm.completeTask(baseline, weightKg: 450, notes: "BCS 3.25")
            coordinator.completePractice(.baseline)
        } else {
            Issue.record("Missing baseline task")
        }

        if let welfare = vm.tasks.first(where: { task in
            types.first { $0.id == task.taskTypeId }?.category == .welfare
        }) {
            vm.completeTask(welfare, notes: "Score 2")
            coordinator.completePractice(.welfare)
        } else {
            Issue.record("Missing welfare task")
        }

        if let vaccination = vm.tasks.first(where: { task in
            types.first { $0.id == task.taskTypeId }?.category == .vaccination
        }) {
            vm.completeTask(vaccination)
            coordinator.completePractice(.vaccination)
        } else {
            Issue.record("Missing vaccination task")
        }

        #expect(coordinator.selections.completedPractices.count == 4)
        #expect(coordinator.isReadyForLoop)
        #expect(RewardsStore.shared.activeBadges.count == 4)
        #expect(RewardsStore.shared.balance >= 1)

        coordinator.resetOnboarding(clearRewards: true)
        DataStore.shared.deactivateDemoMode()
    }

}

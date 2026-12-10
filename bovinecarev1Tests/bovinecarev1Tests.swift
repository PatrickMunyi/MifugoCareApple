//
//  bovinecarev1Tests.swift
//  bovinecarev1Tests
//
//  Created by Patrick Munyi on 24/02/2026.
//

import Testing
@testable import bovinecarev1

import Foundation
import Testing
@testable import bovinecarev1

@Suite("TaskStatusRegressionTests")
@MainActor
struct TaskStatusRegressionTests {

    @Test("Complete task normally")
    func testCompleteTaskNormally() async throws {
        let vm = AppViewModel()
        let task = CareTask(
            id: UUID().uuidString,
            taskTypeId: "tt-general",
            animalId: "animal-1",
            assignedTo: "John",
            scheduledTime: Date().addingTimeInterval(-1800),
            status: .pending
        )
        vm.addTask(task)
        
        let initialModifiedAt = task.modifiedAt
        try? await Task.sleep(nanoseconds: 10_000_000)

        let result = vm.completeTask(task)
        switch result {
        case .success:
            break
        case .failure(let error):
            Issue.record("Expected completeTask to succeed, failed with \(error)")
            return
        }

        let completed = vm.tasks.first { $0.id == task.id }
        #expect(completed?.status == .completed)
        #expect(completed?.completedAt != nil)
        #expect(completed?.modifiedAt != nil && completed!.modifiedAt >= initialModifiedAt)

        // Running markMissedTasks should NOT mark this completed task as missed
        vm.markMissedTasks(graceMinutes: 0)
        let afterMissedCheck = vm.tasks.first { $0.id == task.id }
        #expect(afterMissedCheck?.status == .completed)
    }

    @Test("Complete task with deleted/missing supply")
    func testCompleteTaskWithMissingSupply() async throws {
        let vm = AppViewModel()
        let missingSupplyId = "non-existent-supply-id"
        let task = CareTask(
            id: UUID().uuidString,
            taskTypeId: "tt-general",
            animalId: "animal-1",
            assignedTo: "John",
            scheduledTime: Date(),
            status: .pending
        )
        vm.addTask(task)

        let result = vm.completeTask(task, supplyId: missingSupplyId, supplyQty: 5.0)
        guard case .failure(let error) = result else {
            Issue.record("Expected completeTask to fail with supplyMissing")
            return
        }

        switch error {
        case .supplyMissing(let sid):
            #expect(sid == missingSupplyId)
        default:
            Issue.record("Expected .supplyMissing error, got \(error)")
        }

        let afterAttempt = vm.tasks.first { $0.id == task.id }
        #expect(afterAttempt?.status == .pending)
    }

    @Test("Complete task with insufficient stock")
    func testCompleteTaskWithInsufficientStock() async throws {
        let vm = AppViewModel()
        let lowStockSupply = Supply(
            id: "test-low-supply-\(UUID().uuidString)",
            name: "Test Low Supply",
            category: .feed,
            unitOfMeasure: .kg,
            unitCost: 10,
            currentStock: 2.0,
            reorderLevel: 5.0
        )
        vm.addSupply(lowStockSupply)

        let task = CareTask(
            id: UUID().uuidString,
            taskTypeId: "tt-general",
            animalId: "animal-1",
            assignedTo: "John",
            scheduledTime: Date(),
            status: .pending
        )
        vm.addTask(task)

        let result = vm.completeTask(task, supplyId: lowStockSupply.id, supplyQty: 10.0)
        switch result {
        case .success:
            Issue.record("Expected completeTask to fail with insufficientStock")
            return
        case .failure(let error):
            switch error {
            case .insufficientStock(let needed, let available):
                #expect(needed == 10.0)
                #expect(available == 2.0)
            default:
                Issue.record("Expected .insufficientStock error, got \(error)")
            }
        }

        let afterAttempt = vm.tasks.first { $0.id == task.id }
        #expect(afterAttempt?.status == .pending)
    }
}

// MifugoCare — DemoTransitionService.swift
// Copies the practice-ground farm into the farmer's real farm with fresh IDs.
// Klaxon Digital · December 2026

import Foundation

@MainActor
enum DemoTransitionService {

    struct Edits {
        var farmName: String
        var ownerName: String
        var animalName: String
        var breed: String
        var stage: AnimalStage
        var location: String
        var baselineWeight: Double?
        var vaccinationConfirmed: Bool
    }

    /// Promotes the demo data into a new real farm. Returns false if the demo
    /// has no animals to transfer.
    @discardableResult
    static func promote(_ edits: Edits) -> Bool {
        let demo = DemoDataStore.shared
        let demoAnimals = demo.loadAnimals()
        guard !demoAnimals.isEmpty else { return false }

        var farm = MifugoFarm(name: edits.farmName, ownerName: edits.ownerName)
        DataStore.shared.activateRealFarm(farm: farm)

        // Re-read after activation: activateRealFarm may resolve to an existing
        // farm instead of the freshly-built one.
        if let active = DataStore.shared.activeFarm {
            farm = active
        }

        let demoTaskTypes = demo.loadTaskTypes()
        let demoTasks = demo.loadTasks()
        let demoSupplies = demo.loadSupplies()
        let demoMilk = demo.loadMilkRecords()
        let demoWeights = demo.loadWeightRecords()
        let demoUsage = demo.loadSupplyUsage()
        let demoRestocks = demo.loadSupplyRestocks()

        // ── Remap IDs ───────────────────────────────────────────
        var animalMap: [String: String] = [:]
        var taskTypeMap: [String: String] = [:]
        var supplyMap: [String: String] = [:]
        var taskMap: [String: String] = [:]

        for supply in demoSupplies {
            let newID = UUID().uuidString
            supplyMap[supply.id] = newID
            var copy = supply
            copy.id = newID
            copy.farmId = farm.id
            DataStore.shared.upsertSupply(copy)
        }

        for type in demoTaskTypes {
            let newID = UUID().uuidString
            taskTypeMap[type.id] = newID
            var copy = type
            copy.id = newID
            copy.farmId = farm.id
            if let oldSupply = type.defaultSupplyId {
                copy.defaultSupplyId = supplyMap[oldSupply]
            }
            DataStore.shared.upsertTaskType(copy)
        }

        for animal in demoAnimals {
            let newID = UUID().uuidString
            animalMap[animal.id] = newID
            var copy = animal
            copy.id = newID
            copy.farmId = farm.id
            DataStore.shared.upsertAnimal(copy)
        }

        // Apply the farmer's edits to the practice animal.
        if let focusID = demoAnimals.first?.id, let newID = animalMap[focusID] {
            var focus = demoAnimals[0]
            focus.id = newID
            focus.farmId = farm.id
            focus.name = edits.animalName
            focus.breed = edits.breed
            focus.stage = edits.stage
            focus.location = edits.location
            focus.modifiedAt = Date()
            DataStore.shared.upsertAnimal(focus)
        }

        for task in demoTasks {
            // "Confirm schedule" off means the due vaccination is not copied.
            if !edits.vaccinationConfirmed,
               task.status == .future,
               demoTaskTypes.first(where: { $0.id == task.taskTypeId })?.category == .vaccination {
                continue
            }

            let newID = UUID().uuidString
            taskMap[task.id] = newID
            var copy = task
            copy.id = newID
            copy.farmId = farm.id
            copy.taskTypeId = taskTypeMap[task.taskTypeId] ?? task.taskTypeId
            copy.animalId = animalMap[task.animalId] ?? task.animalId
            DataStore.shared.upsertTask(copy)
        }

        for record in demoMilk {
            var copy = record
            copy.id = UUID().uuidString
            copy.farmId = farm.id
            copy.animalId = animalMap[record.animalId] ?? record.animalId
            DataStore.shared.addMilkRecord(copy)
        }

        for record in demoWeights {
            var copy = record
            copy.id = UUID().uuidString
            copy.farmId = farm.id
            copy.animalId = animalMap[record.animalId] ?? record.animalId
            copy.taskId = nil
            DataStore.shared.addWeightRecord(copy)
        }

        for entry in demoUsage {
            var copy = entry
            copy.id = UUID().uuidString
            copy.farmId = farm.id
            copy.supplyId = supplyMap[entry.supplyId] ?? entry.supplyId
            copy.taskId = entry.taskId.flatMap { taskMap[$0] }
            DataStore.shared.addSupplyUsage(copy)
        }

        for restock in demoRestocks {
            var copy = restock
            copy.id = UUID().uuidString
            copy.farmId = farm.id
            copy.supplyId = supplyMap[restock.supplyId] ?? restock.supplyId
            DataStore.shared.addSupplyRestock(copy)
        }

        // The farmer's own baseline measurement.
        if let weight = edits.baselineWeight,
           let focusID = demoAnimals.first?.id,
           let newID = animalMap[focusID] {
            DataStore.shared.addWeightRecord(WeightRecord(
                farmId: farm.id,
                animalId: newID,
                weightKg: weight
            ))
        }

        return true
    }
}

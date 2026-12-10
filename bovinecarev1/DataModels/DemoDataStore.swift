//
//  DemoDataStore.swift
//  bovinecarev1
//
//  Created by Patrick Munyi on 11/16/26.
//
// MifugoCare — DemoDataStore.swift
// Isolated storage for demo mode. Never touches real farm data.
// Klaxon Digital · November 2026

import Foundation

final class DemoDataStore {
    static let shared = DemoDataStore()

    private let defaults = UserDefaults.standard
    private let prefix = "demo."

    private func key(_ k: String) -> String { prefix + k }

    func seedIfNeeded() {
        guard defaults.object(forKey: key("seeded")) == nil else { return }
        saveLocal(SampleData.animals, forKey: "animals")
        saveLocal(SampleData.supplies, forKey: "supplies")
        saveLocal(SampleData.taskTypes, forKey: "taskTypes")
        saveLocal(SampleData.careTasks, forKey: "tasks")
        saveLocal(SampleData.milkRecords, forKey: "milkRecords")
        saveLocal(SampleData.supplyUsage, forKey: "supplyUsage")
        saveLocal(SampleData.weightRecords, forKey: "weightRecords")
        defaults.set(true, forKey: key("seeded"))
    }

    func reset() {
        ["animals","supplies","taskTypes","tasks","milkRecords","supplyUsage",
         "supplyRestocks","weightRecords","seeded","scenario"]
            .forEach { defaults.removeObject(forKey: key($0)) }
        seedIfNeeded()
    }

    // MARK: - Practice-ground scenario seeding

    var scenarioID: String? {
        defaults.string(forKey: key("scenario"))
    }

    func replace(
        animals: [Animal],
        supplies: [Supply],
        taskTypes: [TaskType],
        tasks: [CareTask],
        milkRecords: [MilkRecord],
        supplyUsage: [SupplyUsage],
        supplyRestocks: [SupplyRestock],
        weightRecords: [WeightRecord],
        scenarioID: String
    ) {
        saveLocal(animals, forKey: "animals")
        saveLocal(supplies, forKey: "supplies")
        saveLocal(taskTypes, forKey: "taskTypes")
        saveLocal(tasks, forKey: "tasks")
        saveLocal(milkRecords, forKey: "milkRecords")
        saveLocal(supplyUsage, forKey: "supplyUsage")
        saveLocal(supplyRestocks, forKey: "supplyRestocks")
        saveLocal(weightRecords, forKey: "weightRecords")
        defaults.set(true, forKey: key("seeded"))
        defaults.set(scenarioID, forKey: key("scenario"))
    }

    func loadAnimals() -> [Animal] { loadLocal([Animal].self, forKey: "animals") ?? [] }
    func loadSupplies() -> [Supply] { loadLocal([Supply].self, forKey: "supplies") ?? [] }
    func loadTaskTypes() -> [TaskType] { loadLocal([TaskType].self, forKey: "taskTypes") ?? [] }
    func loadTasks() -> [CareTask] { loadLocal([CareTask].self, forKey: "tasks") ?? [] }
    func loadMilkRecords() -> [MilkRecord] { loadLocal([MilkRecord].self, forKey: "milkRecords") ?? [] }
    func loadSupplyUsage() -> [SupplyUsage] { loadLocal([SupplyUsage].self, forKey: "supplyUsage") ?? [] }
    func loadSupplyRestocks() -> [SupplyRestock] { loadLocal([SupplyRestock].self, forKey: "supplyRestocks") ?? [] }
    func loadWeightRecords() -> [WeightRecord] { loadLocal([WeightRecord].self, forKey: "weightRecords") ?? [] }

    private func saveLocal<T: Encodable>(_ value: T, forKey k: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key(k))
    }
    private func loadLocal<T: Decodable>(_ type: T.Type, forKey k: String) -> T? {
        guard let data = defaults.data(forKey: key(k)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

// MifugoCare — DemoScenarioSeeder.swift
// Builds the mid-journey demo farm used by the practice ground.
// Everything is written to the isolated DemoDataStore.
// Klaxon Digital · December 2026

import Foundation

struct DemoSeed {
    var animals: [Animal]
    var supplies: [Supply]
    var taskTypes: [TaskType]
    var tasks: [CareTask]
    var milkRecords: [MilkRecord]
    var supplyUsage: [SupplyUsage]
    var supplyRestocks: [SupplyRestock]
    var weightRecords: [WeightRecord]
}

enum DemoScenarioSeeder {

    @MainActor
    static func seedIfNeeded(_ selections: OnboardingSelections) {
        guard let species = selections.species,
              let activity = selections.activity,
              let band = selections.band else { return }

        let scenarioID = selections.scenarioID
        if DemoDataStore.shared.scenarioID == scenarioID { return }

        let seed = build(species: species, activity: activity, band: band)
        DemoDataStore.shared.replace(
            animals: seed.animals,
            supplies: seed.supplies,
            taskTypes: seed.taskTypes,
            tasks: seed.tasks,
            milkRecords: seed.milkRecords,
            supplyUsage: seed.supplyUsage,
            supplyRestocks: seed.supplyRestocks,
            weightRecords: seed.weightRecords,
            scenarioID: scenarioID
        )
    }

    // MARK: - Build

    static func build(species: FarmerSpecies, activity: FarmerActivity, band: SizeBand) -> DemoSeed {
        let now = Date()
        let cal = Calendar.current
        let targetCount = min(band.seedCount(for: species), 6)
        let isDairy = activity.producesMilk
        let speciesPrefix = "demo-\(species.rawValue)-\(activity.rawValue)"

        // ── Animals ─────────────────────────────────────────────
        var animals: [Animal] = []
        for index in 0..<max(targetCount, 1) {
            let name = species.animalNames[index % species.animalNames.count]
            let breed = species.breeds[index % species.breeds.count]
            let ageDays: Int
            switch species {
            case .chicken:
                ageDays = activity == .layer ? -28 : -21
            case .pig:
                ageDays = -60
            case .cattle:
                ageDays = -Int.random(in: 1_200...2_200)
            case .goat, .sheep:
                ageDays = -Int.random(in: 700...1_400)
            }
            let dob = cal.date(byAdding: .day, value: ageDays, to: now)
            animals.append(Animal(
                id: "\(speciesPrefix)-animal-\(index + 1)",
                farmId: "",
                name: name,
                breed: breed,
                stage: species.stage(for: activity),
                location: location(for: species, index: index),
                status: .healthy,
                createdAt: dob ?? now,
                dateOfBirth: dob
            ))
        }
        let focus = animals[0]

        // ── Supplies ────────────────────────────────────────────
        let supplySpecs = supplies(for: species)
        var supplies: [Supply] = []
        for (index, spec) in supplySpecs.enumerated() {
            supplies.append(Supply(
                id: "\(speciesPrefix)-supply-\(index + 1)",
                farmId: "",
                name: spec.name,
                category: spec.category,
                unitOfMeasure: spec.unit,
                unitCost: spec.cost,
                currentStock: spec.stock,
                reorderLevel: spec.reorder
            ))
        }
        let bulk = supplies[0]
        let concentrate = supplies[1]
        let starter = supplies[2]
        let medicine = supplies[3]
        let vaccine = supplies[4]

        let feedingQty: Double = {
            switch species {
            case .cattle: return 3
            case .chicken: return 2
            case .pig: return 2
            case .goat, .sheep: return 2
            }
        }()

        // ── Task types ──────────────────────────────────────────
        let taskTypes: [TaskType] = [
            TaskType(
                id: "\(speciesPrefix)-tt-feeding",
                farmId: "",
                name: "Daily feeding",
                category: .feeding,
                assignedTo: "Me",
                instructions: "Give \(feedingQty.formatted()) \(concentrate.unitOfMeasure.displayName) of \(concentrate.name) to \(focus.name). Bulk feed: \(bulk.name).",
                defaultSupplyId: concentrate.id,
                defaultSupplyQty: feedingQty
            ),
            TaskType(
                id: "\(speciesPrefix)-tt-baseline",
                farmId: "",
                name: "Fast Check — baseline",
                category: .weighing,
                assignedTo: "Me",
                instructions: "Weigh \(focus.name), score body condition 1–5, and add a photo if you're comfortable."
            ),
            TaskType(
                id: "\(speciesPrefix)-tt-welfare",
                farmId: "",
                name: species.welfareMonitoring(for: activity),
                category: .welfare,
                assignedTo: "Me",
                instructions: "Check \(focus.name) for \(species.welfareMonitoring(for: activity).lowercased()). Record what you see."
            ),
            TaskType(
                id: "\(speciesPrefix)-tt-vaccination",
                farmId: "",
                name: species.vaccinationName,
                category: .vaccination,
                assignedTo: "Vet",
                instructions: "Confirm the next \(species.vaccinationName.lowercased()). Use one dose and record the date.",
                defaultSupplyId: vaccine.id,
                defaultSupplyQty: 1
            ),
            TaskType(
                id: "\(speciesPrefix)-tt-weighing",
                farmId: "",
                name: "Routine weighing",
                category: .weighing,
                assignedTo: "Me",
                instructions: "Weigh the youngest animals and compare with last month."
            )
        ]

        // ── Tasks ───────────────────────────────────────────────
        func at(_ hour: Int, _ minute: Int, dayOffset: Int = 0) -> Date {
            let base = cal.date(byAdding: .day, value: dayOffset, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
        }

        var tasks: [CareTask] = [
            CareTask(
                id: "\(speciesPrefix)-task-feeding",
                farmId: "",
                taskTypeId: "\(speciesPrefix)-tt-feeding",
                animalId: focus.id,
                assignedTo: "Me",
                scheduledTime: at(7, 30),
                status: .pending
            ),
            CareTask(
                id: "\(speciesPrefix)-task-baseline",
                farmId: "",
                taskTypeId: "\(speciesPrefix)-tt-baseline",
                animalId: focus.id,
                assignedTo: "Me",
                scheduledTime: at(9, 0),
                status: .pending
            ),
            CareTask(
                id: "\(speciesPrefix)-task-welfare",
                farmId: "",
                taskTypeId: "\(speciesPrefix)-tt-welfare",
                animalId: focus.id,
                assignedTo: "Me",
                scheduledTime: at(10, 0),
                status: .pending
            ),
            CareTask(
                id: "\(speciesPrefix)-task-vaccination",
                farmId: "",
                taskTypeId: "\(speciesPrefix)-tt-vaccination",
                animalId: focus.id,
                assignedTo: "Vet",
                scheduledTime: at(9, 30, dayOffset: 3),
                status: .future
            ),
            CareTask(
                id: "\(speciesPrefix)-task-weighing",
                farmId: "",
                taskTypeId: "\(speciesPrefix)-tt-weighing",
                animalId: animals.count > 1 ? animals[1].id : focus.id,
                assignedTo: "Me",
                scheduledTime: at(8, 0, dayOffset: 5),
                status: .future
            )
        ]

        // A little lived-in history.
        if animals.count > 1 {
            tasks.append(CareTask(
                id: "\(speciesPrefix)-task-feed-2",
                farmId: "",
                taskTypeId: "\(speciesPrefix)-tt-feeding",
                animalId: animals[1].id,
                assignedTo: "Me",
                scheduledTime: at(7, 45, dayOffset: -1),
                completedAt: at(7, 55, dayOffset: -1),
                status: .completed
            ))
        }
        tasks.append(CareTask(
            id: "\(speciesPrefix)-task-weigh-past",
            farmId: "",
            taskTypeId: "\(speciesPrefix)-tt-weighing",
            animalId: focus.id,
            assignedTo: "Me",
            scheduledTime: at(8, 0, dayOffset: -30),
            completedAt: at(8, 20, dayOffset: -30),
            status: .completed
        ))

        // Milking tasks for dairy species.
        if isDairy {
            let milkingType = TaskType(
                id: "\(speciesPrefix)-tt-milking",
                farmId: "",
                name: "Morning milking",
                category: .milking,
                assignedTo: "Me",
                instructions: "Clean the udder, milk until dry and record the volume."
            )
            var types = taskTypes
            types.append(milkingType)

            tasks.append(CareTask(
                id: "\(speciesPrefix)-task-milking-am",
                farmId: "",
                taskTypeId: milkingType.id,
                animalId: focus.id,
                assignedTo: "Me",
                scheduledTime: at(6, 0),
                completedAt: at(6, 20),
                status: .completed,
                milkVolume: isDairy ? (species == .cattle ? 11.5 : 2.4) : nil
            ))
            tasks.append(CareTask(
                id: "\(speciesPrefix)-task-milking-pm",
                farmId: "",
                taskTypeId: milkingType.id,
                animalId: focus.id,
                assignedTo: "Me",
                scheduledTime: at(17, 0),
                status: .future
            ))

            return DemoSeed(
                animals: animals,
                supplies: supplies,
                taskTypes: types,
                tasks: tasks,
                milkRecords: milkRecords(species: species, activity: activity, animals: animals, now: now),
                supplyUsage: usage(species: species, bulk: bulk, concentrate: concentrate, now: now),
                supplyRestocks: restocks(bulk: bulk, now: now),
                weightRecords: weights(species: species, animals: animals, now: now)
            )
        }

        return DemoSeed(
            animals: animals,
            supplies: supplies,
            taskTypes: taskTypes,
            tasks: tasks,
            milkRecords: [],
            supplyUsage: usage(species: species, bulk: bulk, concentrate: concentrate, now: now),
            supplyRestocks: restocks(bulk: bulk, now: now),
            weightRecords: weights(species: species, animals: animals, now: now)
        )
    }

    // MARK: - Supply templates

    private struct SupplySpec {
        let name: String
        let category: SupplyCategory
        let unit: SupplyUnit
        let cost: Double
        let stock: Double
        let reorder: Double
    }

    private static func supplies(for species: FarmerSpecies) -> [SupplySpec] {
        switch species {
        case .cattle:
            return [
                SupplySpec(name: "Maize Hay", category: .feed, unit: .kg, cost: 15, stock: 200, reorder: 50),
                SupplySpec(name: "Dairy Meal", category: .feed, unit: .kg, cost: 55, stock: 28, reorder: 25),
                SupplySpec(name: "Calf Starter", category: .feed, unit: .kg, cost: 70, stock: 6, reorder: 10),
                SupplySpec(name: "Ivermectin", category: .medicine, unit: .dose, cost: 120, stock: 10, reorder: 5),
                SupplySpec(name: "FMD Vaccine", category: .medicine, unit: .dose, cost: 350, stock: 8, reorder: 3)
            ]
        case .chicken:
            return [
                SupplySpec(name: "Chick Mash", category: .feed, unit: .kg, cost: 60, stock: 200, reorder: 50),
                SupplySpec(name: "Growers Mash", category: .feed, unit: .kg, cost: 65, stock: 22, reorder: 20),
                SupplySpec(name: "Finisher Mash", category: .feed, unit: .kg, cost: 62, stock: 6, reorder: 15),
                SupplySpec(name: "Poultry Vitamins", category: .medicine, unit: .litre, cost: 300, stock: 2, reorder: 1),
                SupplySpec(name: "Newcastle Vaccine", category: .medicine, unit: .dose, cost: 20, stock: 10, reorder: 5)
            ]
        case .pig:
            return [
                SupplySpec(name: "Weaner Meal", category: .feed, unit: .kg, cost: 55, stock: 200, reorder: 50),
                SupplySpec(name: "Grower Meal", category: .feed, unit: .kg, cost: 50, stock: 24, reorder: 20),
                SupplySpec(name: "Pig Starter", category: .feed, unit: .kg, cost: 65, stock: 6, reorder: 10),
                SupplySpec(name: "Iron Dextran", category: .medicine, unit: .dose, cost: 250, stock: 10, reorder: 5),
                SupplySpec(name: "CSF Vaccine", category: .medicine, unit: .dose, cost: 180, stock: 8, reorder: 3)
            ]
        case .goat:
            return [
                SupplySpec(name: "Napier Grass", category: .feed, unit: .kg, cost: 5, stock: 200, reorder: 50),
                SupplySpec(name: "Dairy Meal", category: .feed, unit: .kg, cost: 55, stock: 22, reorder: 20),
                SupplySpec(name: "Mineral Block", category: .supplement, unit: .piece, cost: 200, stock: 2, reorder: 4),
                SupplySpec(name: "Dewormer", category: .medicine, unit: .dose, cost: 100, stock: 10, reorder: 5),
                SupplySpec(name: "PPR Vaccine", category: .medicine, unit: .dose, cost: 120, stock: 8, reorder: 3)
            ]
        case .sheep:
            return [
                SupplySpec(name: "Pasture Hay", category: .feed, unit: .kg, cost: 8, stock: 200, reorder: 50),
                SupplySpec(name: "Ewe Meal", category: .feed, unit: .kg, cost: 50, stock: 22, reorder: 20),
                SupplySpec(name: "Mineral Block", category: .supplement, unit: .piece, cost: 200, stock: 2, reorder: 4),
                SupplySpec(name: "Dewormer", category: .medicine, unit: .dose, cost: 100, stock: 10, reorder: 5),
                SupplySpec(name: "PPR Vaccine", category: .medicine, unit: .dose, cost: 120, stock: 8, reorder: 3)
            ]
        }
    }

    // MARK: - Records

    private static func weights(species: FarmerSpecies, animals: [Animal], now: Date) -> [WeightRecord] {
        let cal = Calendar.current
        var records: [WeightRecord] = []
        for (index, animal) in animals.enumerated() {
            let base = species.adultWeightKg * (0.92 + Double(index % 3) * 0.03)
            for month in (0..<6).reversed() {
                guard let date = cal.date(byAdding: .month, value: -month, to: now) else { continue }
                let value = base * (0.96 + Double(5 - month) * 0.008)
                records.append(WeightRecord(
                    id: "\(animal.id)-weight-\(month)",
                    farmId: "",
                    animalId: animal.id,
                    date: date,
                    weightKg: (value * 10).rounded() / 10
                ))
            }
        }
        return records
    }

    private static func milkRecords(
        species: FarmerSpecies,
        activity: FarmerActivity,
        animals: [Animal],
        now: Date
    ) -> [MilkRecord] {
        guard activity.producesMilk else { return [] }
        let cal = Calendar.current
        let daily: Double = species == .cattle ? 10.5 : 2.2
        var records: [MilkRecord] = []
        for animal in animals.prefix(3) {
            for day in 0..<30 {
                guard let date = cal.date(byAdding: .day, value: -day, to: now) else { continue }
                let variance = Double.random(in: -0.8...0.8)
                records.append(MilkRecord(
                    id: "\(animal.id)-milk-am-\(day)",
                    farmId: "",
                    animalId: animal.id,
                    date: cal.date(bySettingHour: 6, minute: 0, second: 0, of: date) ?? date,
                    volumeLitres: max(0.5, daily + variance),
                    session: .morning
                ))
                if day > 0 {
                    records.append(MilkRecord(
                        id: "\(animal.id)-milk-pm-\(day)",
                        farmId: "",
                        animalId: animal.id,
                        date: cal.date(bySettingHour: 17, minute: 0, second: 0, of: date) ?? date,
                        volumeLitres: max(0.4, daily * 0.75 + variance),
                        session: .evening
                    ))
                }
            }
        }
        return records
    }

    private static func usage(
        species: FarmerSpecies,
        bulk: Supply,
        concentrate: Supply,
        now: Date
    ) -> [SupplyUsage] {
        let cal = Calendar.current
        var entries: [SupplyUsage] = []
        for day in 0..<14 {
            guard let date = cal.date(byAdding: .day, value: -day, to: now) else { continue }
            let bulkQty: Double = species == .chicken ? 8 : 12
            entries.append(SupplyUsage(
                id: "demo-usage-bulk-\(day)",
                farmId: "",
                supplyId: bulk.id,
                date: date,
                quantityUsed: bulkQty,
                totalCost: bulkQty * bulk.unitCost
            ))
            entries.append(SupplyUsage(
                id: "demo-usage-concentrate-\(day)",
                farmId: "",
                supplyId: concentrate.id,
                date: date,
                quantityUsed: 3,
                totalCost: 3 * concentrate.unitCost
            ))
        }
        return entries
    }

    private static func restocks(bulk: Supply, now: Date) -> [SupplyRestock] {
        let cal = Calendar.current
        let date = cal.date(byAdding: .day, value: -12, to: now) ?? now
        return [SupplyRestock(
            id: "demo-restock-bulk-1",
            farmId: "",
            supplyId: bulk.id,
            date: date,
            quantityAdded: 50,
            unitCostAtRestock: bulk.unitCost,
            totalCost: 50 * bulk.unitCost
        )]
    }

    private static func location(for species: FarmerSpecies, index: Int) -> String {
        switch species {
        case .cattle:  return index < 3 ? "Shed A" : "Shed B"
        case .chicken: return "Poultry house"
        case .pig:     return "Pig pen"
        case .goat:    return "Goat shed"
        case .sheep:   return "Sheep pen"
        }
    }
}

// MARK: - Demo snapshot

@MainActor
enum DemoSnapshot {
    /// Persist the demo arrays after a practice mutates stock or records, so a
    /// relaunch mid-onboarding doesn't reset the practice ground.
    static func save(from vm: AppViewModel) {
        guard vm.isDemoMode else { return }
        let existingScenario = DemoDataStore.shared.scenarioID ?? "unknown"
        DemoDataStore.shared.replace(
            animals: vm.animals,
            supplies: vm.supplies,
            taskTypes: vm.taskTypes,
            tasks: vm.tasks,
            milkRecords: vm.milkRecords,
            supplyUsage: vm.supplyUsage,
            supplyRestocks: vm.supplyRestocks,
            weightRecords: vm.weightRecords,
            scenarioID: existingScenario
        )
    }
}

// MifugoCare — SampleData.swift
// Seed / preview data for development and first-launch onboarding
// Klaxon Digital · March 2026

import Foundation

enum SampleData {

    // MARK: - Animals

    static let animals: [Animal] = [
        Animal(
            id: "animal-daisy",
            name: "Daisy",
            breed: "Friesian",
            stage: .production,
            location: "Kagwe — Shed A",
            status: .healthy,
            createdAt: Calendar.current.date(byAdding: .year, value: -2, to: Date())!
        ),
        Animal(
            id: "animal-bella",
            name: "Bella",
            breed: "Jersey",
            stage: .production,
            location: "Kagwe — Shed A",
            status: .healthy,
            createdAt: Calendar.current.date(byAdding: .month, value: -18, to: Date())!
        ),
        Animal(
            id: "animal-calf01",
            name: "Calf 01",
            breed: "Friesian Cross",
            stage: .growth,
            location: "Kagwe — Calf Pen",
            status: .healthy,
            createdAt: Calendar.current.date(byAdding: .month, value: -3, to: Date())!
        ),
        Animal(
            id: "animal-rose",
            name: "Rose",
            breed: "Ayrshire",
            stage: .production,
            location: "Kagwe — Shed B",
            status: .healthy,
            createdAt: Calendar.current.date(byAdding: .year, value: -1, to: Date())!
        ),
        Animal(
            id: "animal-old-bessie",
            name: "Old Bessie",
            breed: "Friesian",
            stage: .production,
            location: "Kagwe — Shed B",
            status: .illWithTreatment,
            createdAt: Calendar.current.date(byAdding: .year, value: -5, to: Date())!
        )
    ]

    // MARK: - Supplies

    static let supplies: [Supply] = [
        Supply(
            id: "supply-maize-hay",
            name: "Maize Hay",
            category: .feed,
            unitOfMeasure: .kg,
            unitCost: 15,
            currentStock: 200,
            reorderLevel: 50
        ),
        Supply(
            id: "supply-dairy-meal",
            name: "Dairy Meal",
            category: .feed,
            unitOfMeasure: .kg,
            unitCost: 55,
            currentStock: 80,
            reorderLevel: 25
        ),
        Supply(
            id: "supply-ivermectin",
            name: "Ivermectin",
            category: .medicine,
            unitOfMeasure: .dose,
            unitCost: 120,
            currentStock: 10,
            reorderLevel: 5
        ),
        Supply(
            id: "supply-calcium",
            name: "Calcium Supplement",
            category: .supplement,
            unitOfMeasure: .kg,
            unitCost: 200,
            currentStock: 4,
            reorderLevel: 5          // low stock intentionally
        ),
        Supply(
            id: "supply-fmd-vaccine",
            name: "FMD Vaccine",
            category: .medicine,
            unitOfMeasure: .dose,
            unitCost: 350,
            currentStock: 8,
            reorderLevel: 3
        ),
        Supply(
            id: "supply-napier",
            name: "Napier Grass",
            category: .feed,
            unitOfMeasure: .kg,
            unitCost: 5,
            currentStock: 150,
            reorderLevel: 40
        )
    ]

    // MARK: - Task Types

    static let taskTypes: [TaskType] = [
        TaskType(
            id: "tt-morning-milking",
            name: "Morning Milking",
            category: .milking,
            assignedTo: "John",
            instructions: "1. Clean udder with warm water.\n2. Apply teat dip.\n3. Milk until dry.\n4. Record volume.",
            defaultSupplyId: nil,
            defaultSupplyQty: nil
        ),
        TaskType(
            id: "tt-evening-milking",
            name: "Evening Milking",
            category: .milking,
            assignedTo: "John",
            instructions: "1. Clean udder.\n2. Milk until dry.\n3. Record volume.\n4. Clean milking equipment.",
            defaultSupplyId: nil,
            defaultSupplyQty: nil
        ),
        TaskType(
            id: "tt-daily-feeding",
            name: "Daily Feeding",
            category: .feeding,
            assignedTo: "Mary",
            instructions: "Distribute 5 kg Maize Hay per cow. Add Dairy Meal for production animals.",
            defaultSupplyId: "supply-dairy-meal",
            defaultSupplyQty: 3
        ),
        TaskType(
            id: "tt-fmd-vaccination",
            name: "FMD Vaccination",
            category: .vaccination,
            assignedTo: "Vet",
            instructions: "1. Restrain animal.\n2. Administer 2ml subcutaneous.\n3. Record batch number.",
            defaultSupplyId: "supply-fmd-vaccine",
            defaultSupplyQty: 1
        ),
        TaskType(
            id: "tt-deworming",
            name: "Deworming",
            category: .treatment,
            assignedTo: "Vet",
            instructions: "Administer Ivermectin as per animal weight. Observe for 30 min post-dosing.",
            defaultSupplyId: "supply-ivermectin",
            defaultSupplyQty: 1
        ),
        TaskType(
            id: "tt-weighing",
            name: "Monthly Weighing",
            category: .weighing,
            assignedTo: "Mary",
            instructions: "Use weighband around girth. Record to nearest kg. Compare to last month.",
            defaultSupplyId: nil,
            defaultSupplyQty: nil
        )
    ]

    // MARK: - Care Tasks (today + next 7 days + past)

    static var careTasks: [CareTask] {
        let cal = Calendar.current
        let now = Date()
        func today(_ h: Int, _ m: Int) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: now)!
        }
        func daysAgo(_ d: Int, _ h: Int, _ m: Int) -> Date {
            cal.date(byAdding: .day, value: -d, to: today(h, m))!
        }
        func daysAhead(_ d: Int, _ h: Int, _ m: Int) -> Date {
            cal.date(byAdding: .day, value: d, to: today(h, m))!
        }

        return [
            // TODAY
            CareTask(id: "task-1", taskTypeId: "tt-morning-milking", animalId: "animal-daisy",
                     assignedTo: "John", scheduledTime: today(6, 0), status: .completed,
                     milkVolume: 12.5),
            CareTask(id: "task-2", taskTypeId: "tt-morning-milking", animalId: "animal-bella",
                     assignedTo: "John", scheduledTime: today(6, 30), status: .completed,
                     milkVolume: 8.0),
            CareTask(id: "task-3", taskTypeId: "tt-daily-feeding", animalId: "animal-daisy",
                     assignedTo: "Mary", scheduledTime: today(7, 30), status: .pending),
            CareTask(id: "task-4", taskTypeId: "tt-daily-feeding", animalId: "animal-bella",
                     assignedTo: "Mary", scheduledTime: today(7, 30), status: .pending),
            CareTask(id: "task-5", taskTypeId: "tt-daily-feeding", animalId: "animal-calf01",
                     assignedTo: "Mary", scheduledTime: today(8, 0), status: .pending),
            CareTask(id: "task-6", taskTypeId: "tt-evening-milking", animalId: "animal-daisy",
                     assignedTo: "John", scheduledTime: today(17, 0), status: .future),
            CareTask(id: "task-7", taskTypeId: "tt-evening-milking", animalId: "animal-bella",
                     assignedTo: "John", scheduledTime: today(17, 30), status: .future),
            CareTask(id: "task-8", taskTypeId: "tt-daily-feeding", animalId: "animal-rose",
                     assignedTo: "Mary", scheduledTime: today(7, 45), status: .missed),

            // YESTERDAY
            CareTask(id: "task-9",  taskTypeId: "tt-morning-milking", animalId: "animal-daisy",
                     assignedTo: "John", scheduledTime: daysAgo(1, 6, 0),
                     completedAt: daysAgo(1, 6, 20), status: .completed, milkVolume: 13.0),
            CareTask(id: "task-10", taskTypeId: "tt-morning-milking", animalId: "animal-bella",
                     assignedTo: "John", scheduledTime: daysAgo(1, 6, 30),
                     completedAt: daysAgo(1, 6, 50), status: .completed, milkVolume: 7.5),
            CareTask(id: "task-11", taskTypeId: "tt-daily-feeding", animalId: "animal-daisy",
                     assignedTo: "Mary", scheduledTime: daysAgo(1, 7, 30), status: .missed),
            CareTask(id: "task-12", taskTypeId: "tt-evening-milking", animalId: "animal-daisy",
                     assignedTo: "John", scheduledTime: daysAgo(1, 17, 0),
                     completedAt: daysAgo(1, 17, 25), status: .completed, milkVolume: 9.0),

            // 2 DAYS AGO
            CareTask(id: "task-13", taskTypeId: "tt-morning-milking", animalId: "animal-daisy",
                     assignedTo: "John", scheduledTime: daysAgo(2, 6, 0),
                     completedAt: daysAgo(2, 6, 18), status: .completed, milkVolume: 11.0),
            CareTask(id: "task-14", taskTypeId: "tt-morning-milking", animalId: "animal-bella",
                     assignedTo: "John", scheduledTime: daysAgo(2, 6, 30),
                     completedAt: daysAgo(2, 6, 48), status: .completed, milkVolume: 8.5),
            CareTask(id: "task-15", taskTypeId: "tt-deworming", animalId: "animal-calf01",
                     assignedTo: "Vet", scheduledTime: daysAgo(2, 10, 0),
                     completedAt: daysAgo(2, 10, 30), status: .completed),

            // FUTURE — next 3 days
            CareTask(id: "task-16", taskTypeId: "tt-morning-milking", animalId: "animal-daisy",
                     assignedTo: "John", scheduledTime: daysAhead(1, 6, 0), status: .future),
            CareTask(id: "task-17", taskTypeId: "tt-daily-feeding", animalId: "animal-daisy",
                     assignedTo: "Mary", scheduledTime: daysAhead(1, 7, 30), status: .future),
            CareTask(id: "task-18", taskTypeId: "tt-fmd-vaccination", animalId: "animal-daisy",
                     assignedTo: "Vet", scheduledTime: daysAhead(3, 9, 0), status: .future),
            CareTask(id: "task-19", taskTypeId: "tt-fmd-vaccination", animalId: "animal-bella",
                     assignedTo: "Vet", scheduledTime: daysAhead(3, 9, 30), status: .future),
            CareTask(id: "task-20", taskTypeId: "tt-weighing", animalId: "animal-calf01",
                     assignedTo: "Mary", scheduledTime: daysAhead(5, 8, 0), status: .future)
        ]
    }

    // MARK: - Milk Records

    static var milkRecords: [MilkRecord] {
        let cal = Calendar.current
        let now = Date()
        var records: [MilkRecord] = []
        let animals = ["animal-daisy", "animal-bella", "animal-rose"]
        let morningVol: [String: Double] = ["animal-daisy": 12.0, "animal-bella": 8.0, "animal-rose": 10.0]
        let eveningVol: [String: Double] = ["animal-daisy": 9.0, "animal-bella": 6.0, "animal-rose": 7.5]

        for day in 0..<30 {
            guard let date = cal.date(byAdding: .day, value: -day, to: now) else { continue }
            for animalId in animals {
                let variance = Double.random(in: -1.5...1.5)
                records.append(MilkRecord(
                    animalId: animalId,
                    date: cal.date(bySettingHour: 6, minute: 0, second: 0, of: date)!,
                    volumeLitres: max(0, (morningVol[animalId] ?? 8.0) + variance),
                    session: .morning
                ))
                if day > 0 {
                    records.append(MilkRecord(
                        animalId: animalId,
                        date: cal.date(bySettingHour: 17, minute: 0, second: 0, of: date)!,
                        volumeLitres: max(0, (eveningVol[animalId] ?? 6.0) + variance),
                        session: .evening
                    ))
                }
            }
        }
        return records
    }

    // MARK: - Supply Usage

    static var supplyUsage: [SupplyUsage] {
        let cal = Calendar.current
        let now = Date()
        var usage: [SupplyUsage] = []
        for day in 0..<30 {
            guard let date = cal.date(byAdding: .day, value: -day, to: now) else { continue }
            // Dairy meal used daily for 3 animals
            usage.append(SupplyUsage(
                supplyId: "supply-dairy-meal",
                date: cal.date(bySettingHour: 7, minute: 30, second: 0, of: date)!,
                quantityUsed: 9,
                totalCost: 9 * 55
            ))
            // Maize hay daily
            usage.append(SupplyUsage(
                supplyId: "supply-maize-hay",
                date: cal.date(bySettingHour: 7, minute: 30, second: 0, of: date)!,
                quantityUsed: 15,
                totalCost: 15 * 15
            ))
        }
        return usage
    }

    // MARK: - Weight Records

    static var weightRecords: [WeightRecord] {
        let cal = Calendar.current
        let now = Date()

        // Monthly weighings over the past 6 months for production animals
        // Daisy: ~450 kg, slight growth trend
        // Bella: ~380 kg, steady
        // Calf 01: ~80 kg at start, growing fast to ~140 kg
        let entries: [(animalId: String, month: Int, kg: Double)] = [
            ("animal-daisy",  6, 438.0),
            ("animal-daisy",  5, 441.5),
            ("animal-daisy",  4, 444.0),
            ("animal-daisy",  3, 447.5),
            ("animal-daisy",  2, 450.0),
            ("animal-daisy",  1, 452.0),
            ("animal-daisy",  0, 453.5),

            ("animal-bella",  6, 375.0),
            ("animal-bella",  5, 376.5),
            ("animal-bella",  4, 378.0),
            ("animal-bella",  3, 379.0),
            ("animal-bella",  2, 380.5),
            ("animal-bella",  1, 381.0),
            ("animal-bella",  0, 382.0),

            ("animal-calf01", 6,  78.0),
            ("animal-calf01", 5,  92.0),
            ("animal-calf01", 4, 106.5),
            ("animal-calf01", 3, 118.0),
            ("animal-calf01", 2, 128.5),
            ("animal-calf01", 1, 135.0),
            ("animal-calf01", 0, 141.0),
        ]

        return entries.compactMap { entry in
            guard let date = cal.date(byAdding: .month, value: -entry.month, to: now) else { return nil }
            return WeightRecord(
                animalId: entry.animalId,
                date: cal.date(bySettingHour: 8, minute: 0, second: 0, of: date)!,
                weightKg: entry.kg
            )
        }
    }
}

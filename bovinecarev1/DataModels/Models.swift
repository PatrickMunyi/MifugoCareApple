// MifugoCare — Models.swift
// iOS · SwiftUI · iCloud (CloudKit) compatible
// Klaxon Digital · March 2026

import Foundation
import CloudKit
import UIKit

// MARK: - Enums

enum AnimalStage: String, Codable, CaseIterable, Identifiable, Sendable {
    case calf        = "CALF"
    case heifer      = "HEIFER"
    case growth      = "GROWTH"
    case breeding    = "BREEDING"
    case production  = "PRODUCTION"
    case dryCow      = "DRY_COW"
    case bull        = "BULL"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .calf: return "Calf"
        case .heifer: return "Heifer"
        case .growth: return "Growth"
        case .breeding: return "Breeding"
        case .production: return "Production"
        case .dryCow: return "Dry Cow"
        case .bull: return "Bull"
        }
    }

    var emoji: String {
        switch self {
        case .calf: return "🍼"
        case .heifer: return "🌱"
        case .growth: return "🌿"
        case .breeding: return "❤️"
        case .production: return "🐄"
        case .dryCow: return "🌾"
        case .bull: return "🐂"
        }
    }
}

enum AnimalStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case healthy            = "HEALTHY"
    case illWithTreatment   = "RECOVERING"
    case illWithoutTreatment = "UNDIAGNOSED"
    case culled             = "CULLED"
    case sold               = "SOLD"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .healthy: return "Healthy"
        case .illWithTreatment: return "Ill (Treatment)"
        case .illWithoutTreatment: return "Ill (No Treatment)"
        case .culled: return "Culled"
        case .sold: return "Sold"
        }
    }
}


enum TaskCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case feeding = "FEEDING"
    case milking = "MILKING"
    case breeding = "BREEDING"
    case weighing = "WEIGHING"
    case treatment = "TREATMENT"
    case vaccination = "VACCINATION"
    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
    var emoji: String {
        switch self {
        case .feeding:     return "🌾"
        case .milking:     return "🥛"
        case .breeding:    return "💚"
        case .weighing:    return "⚖️"
        case .treatment:   return "💊"
        case .vaccination: return "💉"
        }
    }
}

enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case pending   = "PENDING"
    case completed = "COMPLETED"
    case missed    = "MISSED"
    case future    = "FUTURE"
}

enum MilkSession: String, Codable, CaseIterable, Sendable {
    case morning = "MORNING"
    case evening = "EVENING"
    var displayName: String { rawValue.capitalized }
}

enum SupplyCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case feed       = "FEED"
    case medicine   = "MEDICINE"
    case supplement = "SUPPLEMENT"
    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
    var emoji: String {
        switch self {
        case .feed:       return "🌾"
        case .medicine:   return "💊"
        case .supplement: return "🧪"
        }
    }
}

enum SupplyUnit: String, Codable, CaseIterable, Sendable {
    case kg    = "KG"
    case piece = "PIECE"
    case dose  = "DOSE"
    case litre = "LITRE"
    case gram  = "GRAM"
    case pack  = "PACK"
    var displayName: String { rawValue.capitalized }
}


// MARK: - Animal

struct Animal: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var breed: String
    var stage: AnimalStage
    var location: String
    var status: AnimalStatus
    var createdAt: Date
    var dateOfBirth: Date?       // 🆕 Added
    var tagNumber: String?       // 🆕 Added
    var photoData: Data?         // 🆕 Added (persist locally, sync via CKAsset)

    nonisolated init(
        id: String = UUID().uuidString,
        name: String,
        breed: String,
        stage: AnimalStage,
        location: String,
        status: AnimalStatus = .healthy,
        createdAt: Date = Date(),
        dateOfBirth: Date? = nil,
        tagNumber: String? = nil,
        photoData: Data? = nil
    ) {
        self.id         = id
        self.name       = name
        self.breed      = breed
        self.stage      = stage
        self.location   = location
        self.status     = status
        self.createdAt  = createdAt
        self.dateOfBirth = dateOfBirth
        self.tagNumber   = tagNumber
        self.photoData   = photoData
    }
}

// MARK: - Codable

extension Animal: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id        = try c.decode(String.self,       forKey: .id)
        name      = try c.decode(String.self,       forKey: .name)
        breed     = try c.decode(String.self,       forKey: .breed)
        stage     = try c.decode(AnimalStage.self,  forKey: .stage)
        location  = try c.decode(String.self,       forKey: .location)
        status    = try c.decode(AnimalStatus.self, forKey: .status)
        createdAt = try c.decode(Date.self,         forKey: .createdAt)
        dateOfBirth = try c.decodeIfPresent(Date.self, forKey: .dateOfBirth)
        tagNumber   = try c.decodeIfPresent(String.self, forKey: .tagNumber)
        photoData   = try c.decodeIfPresent(Data.self, forKey: .photoData)
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,        forKey: .id)
        try c.encode(name,      forKey: .name)
        try c.encode(breed,     forKey: .breed)
        try c.encode(stage,     forKey: .stage)
        try c.encode(location,  forKey: .location)
        try c.encode(status,    forKey: .status)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encodeIfPresent(dateOfBirth, forKey: .dateOfBirth)
        try c.encodeIfPresent(tagNumber,   forKey: .tagNumber)
        try c.encodeIfPresent(photoData,   forKey: .photoData)
    }

    enum CodingKeys: String, CodingKey {
        case id, name, breed, stage, location, status, createdAt, dateOfBirth, tagNumber, photoData
    }
}

// MARK: - CloudKit Mapping

extension Animal {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "Animal", recordID: CKRecord.ID(recordName: id))
        r["name"]       = name
        r["breed"]      = breed
        r["stage"]      = stage.rawValue
        r["location"]   = location
        r["status"]     = status.rawValue
        r["createdAt"]  = createdAt
        if let dob = dateOfBirth { r["dateOfBirth"] = dob }
        if let tag = tagNumber   { r["tagNumber"]   = tag }

        // Save photo as CKAsset if available
        if let data = photoData {
            let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(id).jpg")
            try? data.write(to: tmpURL)
            r["photo"] = CKAsset(fileURL: tmpURL)
        }
        return r
    }

    nonisolated static func from(ckRecord r: CKRecord) -> Animal? {
        guard
            let name      = r["name"]      as? String,
            let breed     = r["breed"]     as? String,
            let stageRaw  = r["stage"]     as? String,
            let stage     = AnimalStage(rawValue: stageRaw),
            let location  = r["location"]  as? String,
            let statusRaw = r["status"]    as? String,
            let status    = AnimalStatus(rawValue: statusRaw),
            let createdAt = r["createdAt"] as? Date
        else { return nil }

        var photoData: Data? = nil
        if let asset = r["photo"] as? CKAsset,
           let url = asset.fileURL,
           let data = try? Data(contentsOf: url) {
            photoData = data
        }

        return Animal(
            id: r.recordID.recordName,
            name: name,
            breed: breed,
            stage: stage,
            location: location,
            status: status,
            createdAt: createdAt,
            dateOfBirth: r["dateOfBirth"] as? Date,
            tagNumber: r["tagNumber"] as? String,
            photoData: photoData
        )
    }
}

// MARK: - TaskType

struct TaskType: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var category: TaskCategory
    var assignedTo: String?
    var instructions: String?
    var defaultSupplyId: String?
    var defaultSupplyQty: Double?

    nonisolated init(
        id: String = UUID().uuidString,
        name: String,
        category: TaskCategory,
        assignedTo: String? = nil,
        instructions: String? = nil,
        defaultSupplyId: String? = nil,
        defaultSupplyQty: Double? = nil
    ) {
        self.id               = id
        self.name             = name
        self.category         = category
        self.assignedTo       = assignedTo
        self.instructions     = instructions
        self.defaultSupplyId  = defaultSupplyId
        self.defaultSupplyQty = defaultSupplyQty
    }
}

extension TaskType: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id               = try c.decode(String.self,       forKey: .id)
        name             = try c.decode(String.self,       forKey: .name)
        category         = try c.decode(TaskCategory.self, forKey: .category)
        assignedTo       = try c.decodeIfPresent(String.self, forKey: .assignedTo)
        instructions     = try c.decodeIfPresent(String.self, forKey: .instructions)
        defaultSupplyId  = try c.decodeIfPresent(String.self, forKey: .defaultSupplyId)
        defaultSupplyQty = try c.decodeIfPresent(Double.self, forKey: .defaultSupplyQty)
    }
    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,       forKey: .id)
        try c.encode(name,     forKey: .name)
        try c.encode(category, forKey: .category)
        try c.encodeIfPresent(assignedTo,       forKey: .assignedTo)
        try c.encodeIfPresent(instructions,     forKey: .instructions)
        try c.encodeIfPresent(defaultSupplyId,  forKey: .defaultSupplyId)
        try c.encodeIfPresent(defaultSupplyQty, forKey: .defaultSupplyQty)
    }
    enum CodingKeys: String, CodingKey {
        case id, name, category, assignedTo, instructions, defaultSupplyId, defaultSupplyQty
    }
}

extension TaskType {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "TaskType", recordID: CKRecord.ID(recordName: id))
        r["name"]     = name
        r["category"] = category.rawValue
        if let a = assignedTo       { r["assignedTo"]      = a }
        if let i = instructions     { r["instructions"]    = i }
        if let s = defaultSupplyId  { r["defaultSupplyId"] = s }
        if let q = defaultSupplyQty { r["defaultSupplyQty"] = q }
        return r
    }
    nonisolated static func from(ckRecord r: CKRecord) -> TaskType? {
        guard
            let name        = r["name"]     as? String,
            let categoryRaw = r["category"] as? String,
            let category    = TaskCategory(rawValue: categoryRaw)
        else { return nil }
        return TaskType(
            id:               r.recordID.recordName,
            name:             name,
            category:         category,
            assignedTo:       r["assignedTo"]       as? String,
            instructions:     r["instructions"]     as? String,
            defaultSupplyId:  r["defaultSupplyId"]  as? String,
            defaultSupplyQty: r["defaultSupplyQty"] as? Double
        )
    }
}

// MARK: - CareTask

struct CareTask: Identifiable, Equatable, Sendable {
    var id: String
    var taskTypeId: String
    var animalId: String
    var assignedTo: String
    var scheduledTime: Date
    var completedAt: Date?
    var status: TaskStatus
    var milkVolume: Double?
    var weightKg: Double?
    var notes: String?

    nonisolated init(
        id: String = UUID().uuidString,
        taskTypeId: String,
        animalId: String,
        assignedTo: String,
        scheduledTime: Date,
        completedAt: Date? = nil,
        status: TaskStatus = .pending,
        milkVolume: Double? = nil,
        weightKg: Double? = nil,
        notes: String? = nil
    ) {
        self.id            = id
        self.taskTypeId    = taskTypeId
        self.animalId      = animalId
        self.assignedTo    = assignedTo
        self.scheduledTime = scheduledTime
        self.completedAt   = completedAt
        self.status        = status
        self.milkVolume    = milkVolume
        self.weightKg      = weightKg
        self.notes         = notes
    }
}

extension CareTask: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self,     forKey: .id)
        taskTypeId    = try c.decode(String.self,     forKey: .taskTypeId)
        animalId      = try c.decode(String.self,     forKey: .animalId)
        assignedTo    = try c.decode(String.self,     forKey: .assignedTo)
        scheduledTime = try c.decode(Date.self,       forKey: .scheduledTime)
        completedAt   = try c.decodeIfPresent(Date.self,   forKey: .completedAt)
        status        = try c.decode(TaskStatus.self, forKey: .status)
        milkVolume    = try c.decodeIfPresent(Double.self, forKey: .milkVolume)
        weightKg      = try c.decodeIfPresent(Double.self, forKey: .weightKg)
        notes         = try c.decodeIfPresent(String.self, forKey: .notes)
    }
    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,            forKey: .id)
        try c.encode(taskTypeId,    forKey: .taskTypeId)
        try c.encode(animalId,      forKey: .animalId)
        try c.encode(assignedTo,    forKey: .assignedTo)
        try c.encode(scheduledTime, forKey: .scheduledTime)
        try c.encodeIfPresent(completedAt, forKey: .completedAt)
        try c.encode(status,        forKey: .status)
        try c.encodeIfPresent(milkVolume, forKey: .milkVolume)
        try c.encodeIfPresent(weightKg,   forKey: .weightKg)
        try c.encodeIfPresent(notes,      forKey: .notes)
    }
    enum CodingKeys: String, CodingKey {
        case id, taskTypeId, animalId, assignedTo, scheduledTime,
             completedAt, status, milkVolume, weightKg, notes
    }
}

extension CareTask {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "CareTask", recordID: CKRecord.ID(recordName: id))
        r["taskTypeId"]    = taskTypeId
        r["animalId"]      = animalId
        r["assignedTo"]    = assignedTo
        r["scheduledTime"] = scheduledTime
        r["status"]        = status.rawValue
        if let c = completedAt { r["completedAt"] = c }
        if let m = milkVolume  { r["milkVolume"]  = m }
        if let w = weightKg    { r["weightKg"]    = w }
        if let n = notes       { r["notes"]       = n }
        return r
    }
    nonisolated static func from(ckRecord r: CKRecord) -> CareTask? {
        guard
            let taskTypeId    = r["taskTypeId"]    as? String,
            let animalId      = r["animalId"]      as? String,
            let assignedTo    = r["assignedTo"]    as? String,
            let scheduledTime = r["scheduledTime"] as? Date,
            let statusRaw     = r["status"]        as? String,
            let status        = TaskStatus(rawValue: statusRaw)
        else { return nil }
        return CareTask(
            id:            r.recordID.recordName,
            taskTypeId:    taskTypeId,
            animalId:      animalId,
            assignedTo:    assignedTo,
            scheduledTime: scheduledTime,
            completedAt:   r["completedAt"] as? Date,
            status:        status,
            milkVolume:    r["milkVolume"]  as? Double,
            weightKg:      r["weightKg"]    as? Double,
            notes:         r["notes"]       as? String
        )
    }
}

// MARK: - WeightRecord

struct WeightRecord: Identifiable, Equatable, Sendable {
    var id: String
    var animalId: String
    var date: Date
    var weightKg: Double
    var taskId: String?

    nonisolated init(
        id: String = UUID().uuidString,
        animalId: String,
        date: Date = Date(),
        weightKg: Double,
        taskId: String? = nil
    ) {
        self.id       = id
        self.animalId = animalId
        self.date     = date
        self.weightKg = weightKg
        self.taskId   = taskId
    }
}

extension WeightRecord: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id       = try c.decode(String.self, forKey: .id)
        animalId = try c.decode(String.self, forKey: .animalId)
        date     = try c.decode(Date.self,   forKey: .date)
        weightKg = try c.decode(Double.self, forKey: .weightKg)
        taskId   = try c.decodeIfPresent(String.self, forKey: .taskId)
    }
    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,       forKey: .id)
        try c.encode(animalId, forKey: .animalId)
        try c.encode(date,     forKey: .date)
        try c.encode(weightKg, forKey: .weightKg)
        try c.encodeIfPresent(taskId, forKey: .taskId)
    }
    enum CodingKeys: String, CodingKey {
        case id, animalId, date, weightKg, taskId
    }
}

extension WeightRecord {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "WeightRecord", recordID: CKRecord.ID(recordName: id))
        r["animalId"] = animalId
        r["date"]     = date
        r["weightKg"] = weightKg
        if let t = taskId { r["taskId"] = t }
        return r
    }
    nonisolated static func from(ckRecord r: CKRecord) -> WeightRecord? {
        guard
            let animalId = r["animalId"] as? String,
            let date     = r["date"]     as? Date,
            let weight   = r["weightKg"] as? Double
        else { return nil }
        return WeightRecord(
            id:       r.recordID.recordName,
            animalId: animalId,
            date:     date,
            weightKg: weight,
            taskId:   r["taskId"] as? String
        )
    }
}

// MARK: - MilkRecord

struct MilkRecord: Identifiable, Equatable, Sendable {
    var id: String
    var animalId: String
    var date: Date
    var volumeLitres: Double
    var session: MilkSession

    nonisolated init(
        id: String = UUID().uuidString,
        animalId: String,
        date: Date,
        volumeLitres: Double,
        session: MilkSession
    ) {
        self.id           = id
        self.animalId     = animalId
        self.date         = date
        self.volumeLitres = volumeLitres
        self.session      = session
    }
}

extension MilkRecord: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id           = try c.decode(String.self,      forKey: .id)
        animalId     = try c.decode(String.self,      forKey: .animalId)
        date         = try c.decode(Date.self,        forKey: .date)
        volumeLitres = try c.decode(Double.self,      forKey: .volumeLitres)
        session      = try c.decode(MilkSession.self, forKey: .session)
    }
    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,           forKey: .id)
        try c.encode(animalId,     forKey: .animalId)
        try c.encode(date,         forKey: .date)
        try c.encode(volumeLitres, forKey: .volumeLitres)
        try c.encode(session,      forKey: .session)
    }
    enum CodingKeys: String, CodingKey {
        case id, animalId, date, volumeLitres, session
    }
}

extension MilkRecord {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "MilkRecord", recordID: CKRecord.ID(recordName: id))
        r["animalId"]     = animalId
        r["date"]         = date
        r["volumeLitres"] = volumeLitres
        r["session"]      = session.rawValue
        return r
    }
    nonisolated static func from(ckRecord r: CKRecord) -> MilkRecord? {
        guard
            let animalId     = r["animalId"]     as? String,
            let date         = r["date"]         as? Date,
            let volumeLitres = r["volumeLitres"] as? Double,
            let sessionRaw   = r["session"]      as? String,
            let session      = MilkSession(rawValue: sessionRaw)
        else { return nil }
        return MilkRecord(
            id:           r.recordID.recordName,
            animalId:     animalId,
            date:         date,
            volumeLitres: volumeLitres,
            session:      session
        )
    }
}

// MARK: - Supply

struct Supply: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var category: SupplyCategory
    var unitOfMeasure: SupplyUnit
    var unitCost: Double
    var currentStock: Double
    var reorderLevel: Double

    var isLowStock: Bool { currentStock <= reorderLevel }

    nonisolated init(
        id: String = UUID().uuidString,
        name: String,
        category: SupplyCategory,
        unitOfMeasure: SupplyUnit,
        unitCost: Double,
        currentStock: Double,
        reorderLevel: Double
    ) {
        self.id            = id
        self.name          = name
        self.category      = category
        self.unitOfMeasure = unitOfMeasure
        self.unitCost      = unitCost
        self.currentStock  = currentStock
        self.reorderLevel  = reorderLevel
    }
}

extension Supply: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self,         forKey: .id)
        name          = try c.decode(String.self,         forKey: .name)
        category      = try c.decode(SupplyCategory.self, forKey: .category)
        unitOfMeasure = try c.decode(SupplyUnit.self,     forKey: .unitOfMeasure)
        unitCost      = try c.decode(Double.self,         forKey: .unitCost)
        currentStock  = try c.decode(Double.self,         forKey: .currentStock)
        reorderLevel  = try c.decode(Double.self,         forKey: .reorderLevel)
    }
    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,            forKey: .id)
        try c.encode(name,          forKey: .name)
        try c.encode(category,      forKey: .category)
        try c.encode(unitOfMeasure, forKey: .unitOfMeasure)
        try c.encode(unitCost,      forKey: .unitCost)
        try c.encode(currentStock,  forKey: .currentStock)
        try c.encode(reorderLevel,  forKey: .reorderLevel)
    }
    enum CodingKeys: String, CodingKey {
        case id, name, category, unitOfMeasure, unitCost, currentStock, reorderLevel
    }
}

extension Supply {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "Supply", recordID: CKRecord.ID(recordName: id))
        r["name"]          = name
        r["category"]      = category.rawValue
        r["unitOfMeasure"] = unitOfMeasure.rawValue
        r["unitCost"]      = unitCost
        r["currentStock"]  = currentStock
        r["reorderLevel"]  = reorderLevel
        return r
    }
    nonisolated static func from(ckRecord r: CKRecord) -> Supply? {
        guard
            let name         = r["name"]          as? String,
            let categoryRaw  = r["category"]      as? String,
            let category     = SupplyCategory(rawValue: categoryRaw),
            let unitRaw      = r["unitOfMeasure"] as? String,
            let unit         = SupplyUnit(rawValue: unitRaw),
            let unitCost     = r["unitCost"]      as? Double,
            let currentStock = r["currentStock"]  as? Double,
            let reorderLevel = r["reorderLevel"]  as? Double
        else { return nil }
        return Supply(
            id:            r.recordID.recordName,
            name:          name,
            category:      category,
            unitOfMeasure: unit,
            unitCost:      unitCost,
            currentStock:  currentStock,
            reorderLevel:  reorderLevel
        )
    }
}

// MARK: - SupplyUsage

struct SupplyUsage: Identifiable, Equatable, Sendable {
    var id: String
    var supplyId: String
    var taskId: String?
    var date: Date
    var quantityUsed: Double
    var totalCost: Double

    nonisolated init(
        id: String = UUID().uuidString,
        supplyId: String,
        taskId: String? = nil,
        date: Date = Date(),
        quantityUsed: Double,
        totalCost: Double
    ) {
        self.id           = id
        self.supplyId     = supplyId
        self.taskId       = taskId
        self.date         = date
        self.quantityUsed = quantityUsed
        self.totalCost    = totalCost
    }
}

extension SupplyUsage: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id           = try c.decode(String.self, forKey: .id)
        supplyId     = try c.decode(String.self, forKey: .supplyId)
        taskId       = try c.decodeIfPresent(String.self, forKey: .taskId)
        date         = try c.decode(Date.self,   forKey: .date)
        quantityUsed = try c.decode(Double.self, forKey: .quantityUsed)
        totalCost    = try c.decode(Double.self, forKey: .totalCost)
    }
    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,           forKey: .id)
        try c.encode(supplyId,     forKey: .supplyId)
        try c.encodeIfPresent(taskId, forKey: .taskId)
        try c.encode(date,         forKey: .date)
        try c.encode(quantityUsed, forKey: .quantityUsed)
        try c.encode(totalCost,    forKey: .totalCost)
    }
    enum CodingKeys: String, CodingKey {
        case id, supplyId, taskId, date, quantityUsed, totalCost
    }
}

extension SupplyUsage {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "SupplyUsage", recordID: CKRecord.ID(recordName: id))
        r["supplyId"]     = supplyId
        r["date"]         = date
        r["quantityUsed"] = quantityUsed
        r["totalCost"]    = totalCost
        if let t = taskId { r["taskId"] = t }
        return r
    }
    nonisolated static func from(ckRecord r: CKRecord) -> SupplyUsage? {
        guard
            let supplyId     = r["supplyId"]     as? String,
            let date         = r["date"]         as? Date,
            let quantityUsed = r["quantityUsed"] as? Double,
            let totalCost    = r["totalCost"]    as? Double
        else { return nil }
        return SupplyUsage(
            id:           r.recordID.recordName,
            supplyId:     supplyId,
            taskId:       r["taskId"] as? String,
            date:         date,
            quantityUsed: quantityUsed,
            totalCost:    totalCost
        )
    }
}

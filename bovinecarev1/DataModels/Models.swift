//
// MifugoCare — Models.swift
// iOS · SwiftUI · iCloud (CloudKit) compatible
// Klaxon Digital · March 2026
// Updated: November 2026 — added farmId to all farm-owned records
//

import Foundation
import CloudKit
import UIKit

// MARK: - Timestamp Protocol

protocol Timestamped {
    var modifiedAt: Date { get set }
}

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
    case welfare = "WELFARE"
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
        case .welfare:     return "🩺"
        }
    }
}

enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case pending   = "PENDING"
    case completed = "COMPLETED"
    case missed    = "MISSED"
    case future    = "FUTURE"
}

enum TaskCadence: String, Codable, CaseIterable, Sendable {
    case daily     = "DAILY"
    case interval  = "INTERVAL"
    case scheduled = "SCHEDULED"
    case adHoc     = "AD_HOC"

    var displayName: String {
        switch self {
        case .daily:     return "Daily"
        case .interval:  return "Interval"
        case .scheduled: return "Scheduled"
        case .adHoc:     return "Ad hoc"
        }
    }

    var icon: String {
        switch self {
        case .daily:     return "repeat"
        case .interval:  return "arrow.clockwise"
        case .scheduled: return "calendar"
        case .adHoc:     return "bolt"
        }
    }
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

struct Animal: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var name: String
    var breed: String
    var stage: AnimalStage
    var location: String
    var status: AnimalStatus
    var createdAt: Date
    var dateOfBirth: Date?
    var tagNumber: String?
    var photoData: Data?
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        name: String,
        breed: String,
        stage: AnimalStage,
        location: String,
        status: AnimalStatus = .healthy,
        createdAt: Date = Date(),
        dateOfBirth: Date? = nil,
        tagNumber: String? = nil,
        photoData: Data? = nil,
        modifiedAt: Date = Date()
    ) {
        self.id          = id
        self.farmId      = farmId
        self.name        = name
        self.breed       = breed
        self.stage       = stage
        self.location    = location
        self.status      = status
        self.createdAt   = createdAt
        self.dateOfBirth = dateOfBirth
        self.tagNumber   = tagNumber
        self.photoData   = photoData
        self.modifiedAt  = modifiedAt
    }
}

extension Animal: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id        = try c.decode(String.self,       forKey: .id)
        farmId    = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        name      = try c.decode(String.self,       forKey: .name)
        breed     = try c.decode(String.self,       forKey: .breed)
        stage     = try c.decode(AnimalStage.self,  forKey: .stage)
        location  = try c.decode(String.self,       forKey: .location)
        status    = try c.decode(AnimalStatus.self, forKey: .status)
        createdAt = try c.decode(Date.self,         forKey: .createdAt)
        dateOfBirth = try c.decodeIfPresent(Date.self, forKey: .dateOfBirth)
        tagNumber   = try c.decodeIfPresent(String.self, forKey: .tagNumber)
        photoData   = try c.decodeIfPresent(Data.self, forKey: .photoData)
        modifiedAt  = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,        forKey: .id)
        try c.encode(farmId,    forKey: .farmId)
        try c.encode(name,      forKey: .name)
        try c.encode(breed,     forKey: .breed)
        try c.encode(stage,     forKey: .stage)
        try c.encode(location,  forKey: .location)
        try c.encode(status,    forKey: .status)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encodeIfPresent(dateOfBirth, forKey: .dateOfBirth)
        try c.encodeIfPresent(tagNumber,   forKey: .tagNumber)
        try c.encodeIfPresent(photoData,   forKey: .photoData)
        try c.encode(modifiedAt, forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, name, breed, stage, location, status, createdAt, dateOfBirth, tagNumber, photoData, modifiedAt
    }
}

extension Animal {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "Animal", recordID: CKRecord.ID(recordName: id))
        r["farmId"]     = farmId
        r["name"]       = name
        r["breed"]      = breed
        r["stage"]      = stage.rawValue
        r["location"]   = location
        r["status"]     = status.rawValue
        r["createdAt"]  = createdAt
        r["modifiedAt"] = modifiedAt
        if let dob = dateOfBirth { r["dateOfBirth"] = dob }
        if let tag = tagNumber   { r["tagNumber"]   = tag }

        // Photos are device-only for now (the baseline photo consent gate).
        // Backup/sync can be opted into later from Profile.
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
            farmId: r["farmId"] as? String ?? "",
            name: name,
            breed: breed,
            stage: stage,
            location: location,
            status: status,
            createdAt: createdAt,
            dateOfBirth: r["dateOfBirth"] as? Date,
            tagNumber: r["tagNumber"] as? String,
            photoData: photoData,
            modifiedAt: r["modifiedAt"] as? Date ?? Date()
        )
    }
}

// MARK: - TaskType

struct TaskType: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var name: String
    var category: TaskCategory
    var assignedTo: String?
    var instructions: String?
    var defaultSupplyId: String?
    var defaultSupplyQty: Double?
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        name: String,
        category: TaskCategory,
        assignedTo: String? = nil,
        instructions: String? = nil,
        defaultSupplyId: String? = nil,
        defaultSupplyQty: Double? = nil,
        modifiedAt: Date = Date()
    ) {
        self.id               = id
        self.farmId           = farmId
        self.name             = name
        self.category         = category
        self.assignedTo       = assignedTo
        self.instructions     = instructions
        self.defaultSupplyId  = defaultSupplyId
        self.defaultSupplyQty = defaultSupplyQty
        self.modifiedAt       = modifiedAt
    }
}

extension TaskType: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id               = try c.decode(String.self,       forKey: .id)
        farmId           = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        name             = try c.decode(String.self,       forKey: .name)
        category         = try c.decode(TaskCategory.self, forKey: .category)
        assignedTo       = try c.decodeIfPresent(String.self, forKey: .assignedTo)
        instructions     = try c.decodeIfPresent(String.self, forKey: .instructions)
        defaultSupplyId  = try c.decodeIfPresent(String.self, forKey: .defaultSupplyId)
        defaultSupplyQty = try c.decodeIfPresent(Double.self, forKey: .defaultSupplyQty)
        modifiedAt       = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,       forKey: .id)
        try c.encode(farmId,   forKey: .farmId)
        try c.encode(name,     forKey: .name)
        try c.encode(category, forKey: .category)
        try c.encodeIfPresent(assignedTo,       forKey: .assignedTo)
        try c.encodeIfPresent(instructions,     forKey: .instructions)
        try c.encodeIfPresent(defaultSupplyId,  forKey: .defaultSupplyId)
        try c.encodeIfPresent(defaultSupplyQty, forKey: .defaultSupplyQty)
        try c.encode(modifiedAt, forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, name, category, assignedTo, instructions, defaultSupplyId, defaultSupplyQty, modifiedAt
    }
}

extension TaskType {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "TaskType", recordID: CKRecord.ID(recordName: id))
        r["farmId"]     = farmId
        r["name"]       = name
        r["category"]   = category.rawValue
        r["modifiedAt"] = modifiedAt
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
            farmId:           r["farmId"] as? String ?? "",
            name:             name,
            category:         category,
            assignedTo:       r["assignedTo"]       as? String,
            instructions:     r["instructions"]     as? String,
            defaultSupplyId:  r["defaultSupplyId"]  as? String,
            defaultSupplyQty: r["defaultSupplyQty"] as? Double,
            modifiedAt:       r["modifiedAt"] as? Date ?? Date()
        )
    }
}

// MARK: - CareTask

struct CareTask: Identifiable, Equatable, Sendable, Timestamped {
    /// Tasks with no named assignee are treated as done by the farmer.
    nonisolated static let defaultAssignee = "Me"

    var id: String
    var farmId: String
    var taskTypeId: String
    var animalId: String
    var assignedTo: String
    var scheduledTime: Date
    var completedAt: Date?
    var status: TaskStatus
    var milkVolume: Double?
    var weightKg: Double?
    var notes: String?
    var cadence: TaskCadence
    var intervalDays: Int?
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        taskTypeId: String,
        animalId: String,
        assignedTo: String = CareTask.defaultAssignee,
        scheduledTime: Date,
        completedAt: Date? = nil,
        status: TaskStatus = .pending,
        milkVolume: Double? = nil,
        weightKg: Double? = nil,
        notes: String? = nil,
        cadence: TaskCadence = .adHoc,
        intervalDays: Int? = nil,
        modifiedAt: Date = Date()
    ) {
        self.id            = id
        self.farmId        = farmId
        self.taskTypeId    = taskTypeId
        self.animalId      = animalId
        self.assignedTo    = Self.normalizedAssignee(assignedTo)
        self.scheduledTime = scheduledTime
        self.completedAt   = completedAt
        self.status        = status
        self.milkVolume    = milkVolume
        self.weightKg      = weightKg
        self.notes         = notes
        self.cadence       = cadence
        self.intervalDays  = intervalDays
        self.modifiedAt    = modifiedAt
    }

    nonisolated static func normalizedAssignee(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultAssignee : trimmed
    }

    var displayAssignee: String {
        Self.normalizedAssignee(assignedTo)
    }
}

extension CareTask: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self,     forKey: .id)
        farmId        = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        taskTypeId    = try c.decode(String.self,     forKey: .taskTypeId)
        animalId      = try c.decode(String.self,     forKey: .animalId)
        assignedTo    = Self.normalizedAssignee(try c.decodeIfPresent(String.self, forKey: .assignedTo) ?? Self.defaultAssignee)
        scheduledTime = try c.decode(Date.self,       forKey: .scheduledTime)
        completedAt   = try c.decodeIfPresent(Date.self,         forKey: .completedAt)
        status        = try c.decode(TaskStatus.self, forKey: .status)
        milkVolume    = try c.decodeIfPresent(Double.self,       forKey: .milkVolume)
        weightKg      = try c.decodeIfPresent(Double.self,       forKey: .weightKg)
        notes         = try c.decodeIfPresent(String.self,       forKey: .notes)
        cadence       = (try c.decodeIfPresent(TaskCadence.self, forKey: .cadence)) ?? .adHoc
        intervalDays  = try c.decodeIfPresent(Int.self,          forKey: .intervalDays)
        modifiedAt    = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,            forKey: .id)
        try c.encode(farmId,        forKey: .farmId)
        try c.encode(taskTypeId,    forKey: .taskTypeId)
        try c.encode(animalId,      forKey: .animalId)
        try c.encode(assignedTo,    forKey: .assignedTo)
        try c.encode(scheduledTime, forKey: .scheduledTime)
        try c.encodeIfPresent(completedAt,  forKey: .completedAt)
        try c.encode(status,        forKey: .status)
        try c.encodeIfPresent(milkVolume,   forKey: .milkVolume)
        try c.encodeIfPresent(weightKg,     forKey: .weightKg)
        try c.encodeIfPresent(notes,        forKey: .notes)
        try c.encode(cadence,               forKey: .cadence)
        try c.encodeIfPresent(intervalDays, forKey: .intervalDays)
        try c.encode(modifiedAt, forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, taskTypeId, animalId, assignedTo, scheduledTime,
             completedAt, status, milkVolume, weightKg, notes,
             cadence, intervalDays, modifiedAt
    }
}

extension CareTask {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "CareTask", recordID: CKRecord.ID(recordName: id))
        r["farmId"]        = farmId
        r["taskTypeId"]    = taskTypeId
        r["animalId"]      = animalId
        r["assignedTo"]    = assignedTo
        r["scheduledTime"] = scheduledTime
        r["status"]        = status.rawValue
        r["cadence"]       = cadence.rawValue
        r["modifiedAt"]    = modifiedAt
        if let c = completedAt  { r["completedAt"]  = c }
        if let m = milkVolume   { r["milkVolume"]   = m }
        if let w = weightKg     { r["weightKg"]     = w }
        if let n = notes        { r["notes"]        = n }
        if let d = intervalDays { r["intervalDays"] = d }
        return r
    }

    nonisolated static func from(ckRecord r: CKRecord) -> CareTask? {
        guard
            let taskTypeId    = r["taskTypeId"]    as? String,
            let animalId      = r["animalId"]      as? String,
            let scheduledTime = r["scheduledTime"] as? Date,
            let statusRaw     = r["status"]        as? String,
            let status        = TaskStatus(rawValue: statusRaw)
        else { return nil }
        let assignedTo = r["assignedTo"] as? String ?? Self.defaultAssignee
        let cadence: TaskCadence = {
            guard let raw = r["cadence"] as? String else { return .adHoc }
            return TaskCadence(rawValue: raw) ?? .adHoc
        }()
        return CareTask(
            id:            r.recordID.recordName,
            farmId:        r["farmId"] as? String ?? "",
            taskTypeId:    taskTypeId,
            animalId:      animalId,
            assignedTo:    assignedTo,
            scheduledTime: scheduledTime,
            completedAt:   r["completedAt"]  as? Date,
            status:        status,
            milkVolume:    r["milkVolume"]   as? Double,
            weightKg:      r["weightKg"]     as? Double,
            notes:         r["notes"]        as? String,
            cadence:       cadence,
            intervalDays:  r["intervalDays"] as? Int,
            modifiedAt:    r["modifiedAt"] as? Date ?? r.creationDate ?? scheduledTime
        )
    }
}

// MARK: - WeightRecord

struct WeightRecord: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var animalId: String
    var date: Date
    var weightKg: Double
    var taskId: String?
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        animalId: String,
        date: Date = Date(),
        weightKg: Double,
        taskId: String? = nil,
        modifiedAt: Date = Date()
    ) {
        self.id         = id
        self.farmId     = farmId
        self.animalId   = animalId
        self.date       = date
        self.weightKg   = weightKg
        self.taskId     = taskId
        self.modifiedAt = modifiedAt
    }
}

extension WeightRecord: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id         = try c.decode(String.self, forKey: .id)
        farmId     = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        animalId   = try c.decode(String.self, forKey: .animalId)
        date       = try c.decode(Date.self,   forKey: .date)
        weightKg   = try c.decode(Double.self, forKey: .weightKg)
        taskId     = try c.decodeIfPresent(String.self, forKey: .taskId)
        modifiedAt = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,         forKey: .id)
        try c.encode(farmId,     forKey: .farmId)
        try c.encode(animalId,   forKey: .animalId)
        try c.encode(date,       forKey: .date)
        try c.encode(weightKg,   forKey: .weightKg)
        try c.encodeIfPresent(taskId, forKey: .taskId)
        try c.encode(modifiedAt, forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, animalId, date, weightKg, taskId, modifiedAt
    }
}

extension WeightRecord {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "WeightRecord", recordID: CKRecord.ID(recordName: id))
        r["farmId"]     = farmId
        r["animalId"]   = animalId
        r["date"]       = date
        r["weightKg"]   = weightKg
        r["modifiedAt"] = modifiedAt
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
            id:         r.recordID.recordName,
            farmId:     r["farmId"] as? String ?? "",
            animalId:   animalId,
            date:       date,
            weightKg:   weight,
            taskId:     r["taskId"] as? String,
            modifiedAt: r["modifiedAt"] as? Date ?? Date()
        )
    }
}

// MARK: - MilkRecord

struct MilkRecord: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var animalId: String
    var date: Date
    var volumeLitres: Double
    var session: MilkSession
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        animalId: String,
        date: Date,
        volumeLitres: Double,
        session: MilkSession,
        modifiedAt: Date = Date()
    ) {
        self.id           = id
        self.farmId       = farmId
        self.animalId     = animalId
        self.date         = date
        self.volumeLitres = volumeLitres
        self.session      = session
        self.modifiedAt   = modifiedAt
    }
}

extension MilkRecord: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id           = try c.decode(String.self,      forKey: .id)
        farmId       = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        animalId     = try c.decode(String.self,      forKey: .animalId)
        date         = try c.decode(Date.self,        forKey: .date)
        volumeLitres = try c.decode(Double.self,      forKey: .volumeLitres)
        session      = try c.decode(MilkSession.self, forKey: .session)
        modifiedAt   = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,           forKey: .id)
        try c.encode(farmId,       forKey: .farmId)
        try c.encode(animalId,     forKey: .animalId)
        try c.encode(date,         forKey: .date)
        try c.encode(volumeLitres, forKey: .volumeLitres)
        try c.encode(session,      forKey: .session)
        try c.encode(modifiedAt,   forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, animalId, date, volumeLitres, session, modifiedAt
    }
}

extension MilkRecord {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "MilkRecord", recordID: CKRecord.ID(recordName: id))
        r["farmId"]       = farmId
        r["animalId"]     = animalId
        r["date"]         = date
        r["volumeLitres"] = volumeLitres
        r["session"]      = session.rawValue
        r["modifiedAt"]   = modifiedAt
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
            farmId:       r["farmId"] as? String ?? "",
            animalId:     animalId,
            date:         date,
            volumeLitres: volumeLitres,
            session:      session,
            modifiedAt:   r["modifiedAt"] as? Date ?? Date()
        )
    }
}

// MARK: - Supply

struct Supply: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var name: String
    var category: SupplyCategory
    var unitOfMeasure: SupplyUnit
    var unitCost: Double
    var currentStock: Double
    var reorderLevel: Double
    var modifiedAt: Date

    var isLowStock: Bool { currentStock <= reorderLevel }

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        name: String,
        category: SupplyCategory,
        unitOfMeasure: SupplyUnit,
        unitCost: Double,
        currentStock: Double,
        reorderLevel: Double,
        modifiedAt: Date = Date()
    ) {
        self.id            = id
        self.farmId        = farmId
        self.name          = name
        self.category      = category
        self.unitOfMeasure = unitOfMeasure
        self.unitCost      = unitCost
        self.currentStock  = currentStock
        self.reorderLevel  = reorderLevel
        self.modifiedAt    = modifiedAt
    }
}

extension Supply: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self,         forKey: .id)
        farmId        = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        name          = try c.decode(String.self,         forKey: .name)
        category      = try c.decode(SupplyCategory.self, forKey: .category)
        unitOfMeasure = try c.decode(SupplyUnit.self,     forKey: .unitOfMeasure)
        unitCost      = try c.decode(Double.self,         forKey: .unitCost)
        currentStock  = try c.decode(Double.self,         forKey: .currentStock)
        reorderLevel  = try c.decode(Double.self,         forKey: .reorderLevel)
        modifiedAt    = try c.decodeIfPresent(Date.self,  forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,            forKey: .id)
        try c.encode(farmId,        forKey: .farmId)
        try c.encode(name,          forKey: .name)
        try c.encode(category,      forKey: .category)
        try c.encode(unitOfMeasure, forKey: .unitOfMeasure)
        try c.encode(unitCost,      forKey: .unitCost)
        try c.encode(currentStock,  forKey: .currentStock)
        try c.encode(reorderLevel,  forKey: .reorderLevel)
        try c.encode(modifiedAt,    forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, name, category, unitOfMeasure, unitCost, currentStock, reorderLevel, modifiedAt
    }
}

extension Supply {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "Supply", recordID: CKRecord.ID(recordName: id))
        r["farmId"]        = farmId
        r["name"]          = name
        r["category"]      = category.rawValue
        r["unitOfMeasure"] = unitOfMeasure.rawValue
        r["unitCost"]      = unitCost
        r["currentStock"]  = currentStock
        r["reorderLevel"]  = reorderLevel
        r["modifiedAt"]    = modifiedAt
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
            farmId:        r["farmId"] as? String ?? "",
            name:          name,
            category:      category,
            unitOfMeasure: unit,
            unitCost:      unitCost,
            currentStock:  currentStock,
            reorderLevel:  reorderLevel,
            modifiedAt:    r["modifiedAt"] as? Date ?? Date()
        )
    }
}

// MARK: - SupplyUsage

struct SupplyUsage: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var supplyId: String
    var taskId: String?
    var date: Date
    var quantityUsed: Double
    var totalCost: Double
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        supplyId: String,
        taskId: String? = nil,
        date: Date = Date(),
        quantityUsed: Double,
        totalCost: Double,
        modifiedAt: Date = Date()
    ) {
        self.id           = id
        self.farmId       = farmId
        self.supplyId     = supplyId
        self.taskId       = taskId
        self.date         = date
        self.quantityUsed = quantityUsed
        self.totalCost    = totalCost
        self.modifiedAt   = modifiedAt
    }
}

extension SupplyUsage: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id           = try c.decode(String.self, forKey: .id)
        farmId       = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        supplyId     = try c.decode(String.self, forKey: .supplyId)
        taskId       = try c.decodeIfPresent(String.self, forKey: .taskId)
        date         = try c.decode(Date.self,   forKey: .date)
        quantityUsed = try c.decode(Double.self, forKey: .quantityUsed)
        totalCost    = try c.decode(Double.self, forKey: .totalCost)
        modifiedAt   = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,           forKey: .id)
        try c.encode(farmId,       forKey: .farmId)
        try c.encode(supplyId,     forKey: .supplyId)
        try c.encodeIfPresent(taskId, forKey: .taskId)
        try c.encode(date,         forKey: .date)
        try c.encode(quantityUsed, forKey: .quantityUsed)
        try c.encode(totalCost,    forKey: .totalCost)
        try c.encode(modifiedAt,   forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, supplyId, taskId, date, quantityUsed, totalCost, modifiedAt
    }
}

extension SupplyUsage {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "SupplyUsage", recordID: CKRecord.ID(recordName: id))
        r["farmId"]       = farmId
        r["supplyId"]     = supplyId
        r["date"]         = date
        r["quantityUsed"] = quantityUsed
        r["totalCost"]    = totalCost
        r["modifiedAt"]   = modifiedAt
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
            farmId:       r["farmId"] as? String ?? "",
            supplyId:     supplyId,
            taskId:       r["taskId"] as? String,
            date:         date,
            quantityUsed: quantityUsed,
            totalCost:    totalCost,
            modifiedAt:   r["modifiedAt"] as? Date ?? Date()
        )
    }
}

// MARK: - SupplyRestock

struct SupplyRestock: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var farmId: String
    var supplyId: String
    var date: Date
    var quantityAdded: Double
    var unitCostAtRestock: Double
    var totalCost: Double
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        farmId: String = "",
        supplyId: String,
        date: Date = Date(),
        quantityAdded: Double,
        unitCostAtRestock: Double,
        totalCost: Double,
        modifiedAt: Date = Date()
    ) {
        self.id                 = id
        self.farmId             = farmId
        self.supplyId           = supplyId
        self.date               = date
        self.quantityAdded      = quantityAdded
        self.unitCostAtRestock  = unitCostAtRestock
        self.totalCost          = totalCost
        self.modifiedAt         = modifiedAt
    }
}

extension SupplyRestock: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id                = try c.decode(String.self, forKey: .id)
        farmId            = try c.decodeIfPresent(String.self, forKey: .farmId) ?? ""
        supplyId          = try c.decode(String.self, forKey: .supplyId)
        date              = try c.decode(Date.self,   forKey: .date)
        quantityAdded     = try c.decode(Double.self, forKey: .quantityAdded)
        unitCostAtRestock = try c.decode(Double.self, forKey: .unitCostAtRestock)
        totalCost         = try c.decode(Double.self, forKey: .totalCost)
        modifiedAt        = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,                forKey: .id)
        try c.encode(farmId,            forKey: .farmId)
        try c.encode(supplyId,          forKey: .supplyId)
        try c.encode(date,              forKey: .date)
        try c.encode(quantityAdded,     forKey: .quantityAdded)
        try c.encode(unitCostAtRestock, forKey: .unitCostAtRestock)
        try c.encode(totalCost,         forKey: .totalCost)
        try c.encode(modifiedAt,        forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, farmId, supplyId, date, quantityAdded, unitCostAtRestock, totalCost, modifiedAt
    }
}

extension SupplyRestock {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "SupplyRestock", recordID: CKRecord.ID(recordName: id))
        r["farmId"]            = farmId
        r["supplyId"]          = supplyId
        r["date"]              = date
        r["quantityAdded"]     = quantityAdded
        r["unitCostAtRestock"] = unitCostAtRestock
        r["totalCost"]         = totalCost
        r["modifiedAt"]        = modifiedAt
        return r
    }

    nonisolated static func from(ckRecord r: CKRecord) -> SupplyRestock? {
        guard
            let supplyId          = r["supplyId"]          as? String,
            let date              = r["date"]              as? Date,
            let quantityAdded     = r["quantityAdded"]     as? Double,
            let unitCostAtRestock = r["unitCostAtRestock"] as? Double,
            let totalCost         = r["totalCost"]         as? Double
        else { return nil }
        return SupplyRestock(
            id:                r.recordID.recordName,
            farmId:            r["farmId"] as? String ?? "",
            supplyId:          supplyId,
            date:              date,
            quantityAdded:     quantityAdded,
            unitCostAtRestock: unitCostAtRestock,
            totalCost:         totalCost,
            modifiedAt:        r["modifiedAt"] as? Date ?? Date()
        )
    }
}
// MARK: - MifugoFarm

struct MifugoFarm: Identifiable, Equatable, Sendable, Timestamped {
    var id: String
    var name: String
    var ownerName: String
    var createdAt: Date
    var modifiedAt: Date

    nonisolated init(
        id: String = UUID().uuidString,
        name: String,
        ownerName: String = "",
        createdAt: Date = Date(),
        modifiedAt: Date = Date()
    ) {
        self.id         = id
        self.name       = name
        self.ownerName  = ownerName
        self.createdAt  = createdAt
        self.modifiedAt = modifiedAt
    }
}

extension MifugoFarm: Codable {
    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id         = try c.decode(String.self, forKey: .id)
        name       = try c.decode(String.self, forKey: .name)
        ownerName  = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        createdAt  = try c.decode(Date.self,   forKey: .createdAt)
        modifiedAt = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,         forKey: .id)
        try c.encode(name,       forKey: .name)
        try c.encode(ownerName,  forKey: .ownerName)
        try c.encode(createdAt,  forKey: .createdAt)
        try c.encode(modifiedAt, forKey: .modifiedAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, name, ownerName, createdAt, modifiedAt
    }
}

extension MifugoFarm {
    nonisolated var ckRecord: CKRecord {
        let r = CKRecord(recordType: "Farm", recordID: CKRecord.ID(recordName: id))
        r["name"]       = name
        r["ownerName"]  = ownerName
        r["createdAt"]  = createdAt
        r["modifiedAt"] = modifiedAt
        return r
    }

    nonisolated static func from(ckRecord r: CKRecord) -> MifugoFarm? {
        guard
            let name      = r["name"]      as? String,
            let createdAt = r["createdAt"] as? Date
        else { return nil }
        return MifugoFarm(
            id:         r.recordID.recordName,
            name:       name,
            ownerName:  r["ownerName"] as? String ?? "",
            createdAt:  createdAt,
            modifiedAt: r["modifiedAt"] as? Date ?? Date()
        )
    }
}

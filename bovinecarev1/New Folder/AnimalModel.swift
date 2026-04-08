//
//  DataModel.swift
//  bovinecarev1
//
//  Created by Patrick Munyi on 24/02/2026.
//// Models/Animal.swift
import Foundation
import SwiftData

@Model
final class Animal {
    var animalID: String
    var name: String?
    var dateOfBirth: Date
    var breed: String
    var currentStage: AnimalStage
    var stageStartDate: Date
    var location: String
    var status: AnimalStatus
    var cullingDate: Date?
    var cullingReason: String?
    
    // Relationships
    @Relationship(deleteRule: .cascade) var taskLogs: [TaskLog]?
    @Relationship(deleteRule: .cascade) var milkProductions: [MilkProduction]?
    
    init(animalID: String, name: String? = nil, dateOfBirth: Date, breed: String,
         currentStage: AnimalStage, location: String, status: AnimalStatus = .active) {
        self.animalID = animalID
        self.name = name
        self.dateOfBirth = dateOfBirth
        self.breed = breed
        self.currentStage = currentStage
        self.stageStartDate = Date()
        self.location = location
        self.status = status
    }
}

enum AnimalStage: String, CaseIterable, Codable {
    case newborn = "Newborn"
    case weaning = "Weaning"
    case growth = "Growth"
    case breeding = "Breeding"
    case inCalfHeifer = "In-Calf Heifer"
    case calving = "Calving"
    case production = "Production"
    case culling = "Culling"
}

enum AnimalStatus: String, CaseIterable, Codable {
    case active = "Active"
    case culled = "Culled"
    case deceased = "Deceased"
    case sold = "Sold"
}


//
//  ContinuationCoordinator.swift
//  bovinecarev1
//
//  Created by Patrick Munyi on 11/16/26.
//
// MifugoCare — ContinuationCoordinator.swift
// Remembers the original user action when a prerequisite is missing.
// Klaxon Digital · November 2026

import SwiftUI
import Combine

enum PendingAction: String, Codable {
    case addAnimal
    case addTask
    case addSupply
    case addTaskType
    case recordProduction
}

@MainActor
final class ContinuationCoordinator: ObservableObject {
    static let shared = ContinuationCoordinator()

    @Published var pendingAction: PendingAction?
    @Published var resumedAnimalId: String?

    private let defaults = UserDefaults.standard
    private let actionKey = "continuation.pendingAction"

    private init() {
        pendingAction = defaults.string(forKey: actionKey).flatMap(PendingAction.init(rawValue:))
    }

    /// Call when a user taps an action that has an unmet prerequisite.
    func begin(_ action: PendingAction) {
        pendingAction = action
        defaults.set(action.rawValue, forKey: actionKey)
    }

    /// Call after the prerequisite is satisfied. Returns the action to resume.
    @discardableResult
    func resume(animalId: String? = nil) -> PendingAction? {
        let action = pendingAction
        pendingAction = nil
        resumedAnimalId = animalId
        defaults.removeObject(forKey: actionKey)
        return action
    }

    func cancel() {
        pendingAction = nil
        resumedAnimalId = nil
        defaults.removeObject(forKey: actionKey)
    }
}

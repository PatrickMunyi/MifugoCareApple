// MifugoCare — RewardsStore.swift
// Badges and the Sifa Token ledger. Rewards are earned in the practice ground
// and survive the move to a real farm.
// Klaxon Digital · December 2026

import Foundation
import Combine

struct BadgeAward: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var badge: BadgeID
    var earnedAt: Date = Date()
    var sourcePractice: PracticeID?
    var isLegacy: Bool = false
    var withdrawn: Bool = false
}

enum TokenEntryKind: String, Codable {
    case award, spend, adjust
}

struct TokenLedgerEntry: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var kind: TokenEntryKind
    var amount: Int
    var reason: String
    var createdAt: Date = Date()
    var idempotencyKey: String?
}

@MainActor
final class RewardsStore: ObservableObject {
    static let shared = RewardsStore()

    @Published private(set) var badges: [BadgeAward] = []
    @Published private(set) var ledger: [TokenLedgerEntry] = []

    private let defaults = UserDefaults.standard
    private let badgesKey = "rewards.badges.v1"
    private let ledgerKey = "rewards.ledger.v1"

    private init() {
        load()
    }

    // MARK: - Derived

    var balance: Int {
        ledger.reduce(0) { $0 + $1.amount }
    }

    var activeBadges: [BadgeAward] {
        badges.filter { !$0.withdrawn }
    }

    var legacyBadges: [BadgeAward] {
        badges.filter { $0.isLegacy || $0.withdrawn }
    }

    func hasBadge(_ badge: BadgeID) -> Bool {
        activeBadges.contains { $0.badge == badge }
    }

    func badgeAward(for badge: BadgeID) -> BadgeAward? {
        activeBadges.first { $0.badge == badge }
    }

    // MARK: - Awarding

    @discardableResult
    func award(_ badge: BadgeID, sourcePractice: PracticeID? = nil) -> BadgeAward? {
        guard !hasBadge(badge) else { return nil }
        let award = BadgeAward(badge: badge, sourcePractice: sourcePractice)
        badges.append(award)
        saveBadges()
        return award
    }

    @discardableResult
    func awardToken(_ amount: Int, reason: String, idempotencyKey: String? = nil) -> TokenLedgerEntry? {
        if let key = idempotencyKey,
           ledger.contains(where: { $0.idempotencyKey == key }) {
            return nil
        }
        let entry = TokenLedgerEntry(
            kind: .award,
            amount: amount,
            reason: reason,
            idempotencyKey: idempotencyKey
        )
        ledger.append(entry)
        saveLedger()
        return entry
    }

    @discardableResult
    func spendToken(_ amount: Int, reason: String) -> TokenLedgerEntry? {
        guard amount > 0, balance >= amount else { return nil }
        let entry = TokenLedgerEntry(kind: .spend, amount: -amount, reason: reason)
        ledger.append(entry)
        saveLedger()
        return entry
    }

    func withdrawBadge(_ id: String) {
        guard let index = badges.firstIndex(where: { $0.id == id }) else { return }
        badges[index].withdrawn = true
        saveBadges()
    }

    func reset() {
        badges = []
        ledger = []
        saveBadges()
        saveLedger()
    }

    // MARK: - Persistence

    private func load() {
        if let data = defaults.data(forKey: badgesKey),
           let decoded = try? JSONDecoder().decode([BadgeAward].self, from: data) {
            badges = decoded
        }
        if let data = defaults.data(forKey: ledgerKey),
           let decoded = try? JSONDecoder().decode([TokenLedgerEntry].self, from: data) {
            ledger = decoded
        }
    }

    private func saveBadges() {
        if let data = try? JSONEncoder().encode(badges) {
            defaults.set(data, forKey: badgesKey)
        }
    }

    private func saveLedger() {
        if let data = try? JSONEncoder().encode(ledger) {
            defaults.set(data, forKey: ledgerKey)
        }
    }
}

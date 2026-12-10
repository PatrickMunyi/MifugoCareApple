// MifugoCare — RewardsSection.swift
// Profile section for onboarding badges and the Sifa Token balance.
// Klaxon Digital · December 2026

import SwiftUI

struct RewardsProfileSection: View {
    @ObservedObject private var rewards = RewardsStore.shared

    var body: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sifa Token")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Earned on the practice ground")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Text("\(rewards.balance)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.amber)
            }

            if rewards.activeBadges.isEmpty {
                Text("Complete a practice to earn your first badge.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(rewards.activeBadges) { award in
                            badgeChip(award, legacy: false)
                        }
                        ForEach(rewards.legacyBadges) { award in
                            badgeChip(award, legacy: true)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text("Rewards")
                .font(.system(size: 13, weight: .semibold))
        }
    }

    private func badgeChip(_ award: BadgeAward, legacy: Bool) -> some View {
        VStack(spacing: 5) {
            Image(systemName: award.badge.icon)
                .font(.system(size: 18))
                .foregroundStyle(legacy ? Theme.secondaryText : Theme.green)
            Text(award.badge.swahiliName)
                .font(.system(size: 9, weight: .medium))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .foregroundStyle(Theme.primaryText)
            if legacy {
                Text("Legacy")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .frame(width: 78)
        .padding(.vertical, 9)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(legacy ? Color.clear : Theme.green.opacity(0.2), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(award.badge.swahiliName) badge\(legacy ? ", legacy" : "")")
    }
}

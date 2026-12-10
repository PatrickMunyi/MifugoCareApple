// MifugoCare — AchievementsView.swift
// Goals & badges: streaks, production targets, animal milestones
// Klaxon Digital · April 2026

import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var selectedType: AchievementType? = nil

    private var displayed: [Achievement] {
        let all = vm.achievements
        guard let filter = selectedType else { return all }
        return all.filter { $0.type == filter }
    }

    private var earned:   [Achievement] { displayed.filter { $0.isEarned } }
    private var unearned: [Achievement] { displayed.filter { !$0.isEarned }
                                              .sorted { $0.progress > $1.progress } }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Summary banner
                AchievementsBanner()
                    .padding(.horizontal, 16)

                // Filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        FilterChip(label: "All", icon: "square.grid.2x2",
                                   selected: selectedType == nil) {
                            selectedType = nil
                        }
                        FilterChip(label: "Streaks", icon: "flame",
                                   selected: selectedType == .streak) {
                            selectedType = selectedType == .streak ? nil : .streak
                        }
                        FilterChip(label: "Production", icon: "drop",
                                   selected: selectedType == .production) {
                            selectedType = selectedType == .production ? nil : .production
                        }
                        FilterChip(label: "Milestones", icon: "star",
                                   selected: selectedType == .milestone) {
                            selectedType = selectedType == .milestone ? nil : .milestone
                        }
                    }
                    .padding(.horizontal, 16)
                }

                // Earned section
                if !earned.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Earned", icon: "checkmark.seal.fill",
                                      color: Color("MifugoGreen"))
                            .padding(.horizontal, 16)

                        LazyVGrid(
                            columns: [GridItem(.flexible()), GridItem(.flexible())],
                            spacing: 12
                        ) {
                            ForEach(earned) { achievement in
                                EarnedBadgeCard(achievement: achievement)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }

                // In-progress section
                if !unearned.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "In Progress", icon: "clock",
                                      color: .secondary)
                            .padding(.horizontal, 16)

                        VStack(spacing: 10) {
                            ForEach(unearned) { achievement in
                                AchievementProgressRow(achievement: achievement)
                                    .padding(.horizontal, 16)
                            }
                        }
                    }
                }

                Spacer(minLength: 24)
            }
            .padding(.top, 8)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Achievements Banner

private struct AchievementsBanner: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        let earned = vm.earnedAchievements.count
        let total  = vm.achievements.count
        let streak = vm.currentTaskStreak

        HStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("\(earned)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("MifugoGreen"))
                Text("Earned")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 50)

            VStack(spacing: 4) {
                Text("\(total - earned)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                Text("Remaining")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 50)

            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(Color("MifugoOrange"))
                    Text("\(streak)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(Color("MifugoOrange"))
                }
                Text("Day Streak")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Earned Badge Card

private struct EarnedBadgeCard: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color(achievement.color).opacity(0.15))
                    .frame(width: 60, height: 60)
                Image(systemName: achievement.icon)
                    .font(.title2)
                    .foregroundStyle(Color(achievement.color))
            }
            Text(achievement.title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Text(achievement.description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if let date = achievement.earnedAt {
                Text(date, style: .date)
                    .font(.caption2)
                    .foregroundStyle(Color(achievement.color))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .stroke(Color(achievement.color).opacity(0.3), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Achievement Progress Row (shared with HomeView)

struct AchievementProgressRow: View {
    let achievement: Achievement

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(achievement.color).opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: achievement.icon)
                    .font(.body)
                    .foregroundStyle(Color(achievement.color))
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(achievement.title)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(progressLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: Theme.Radius.xs, style: .continuous)
                            .fill(Color(.systemFill))
                            .frame(height: 7)
                        RoundedRectangle(cornerRadius: Theme.Radius.xs, style: .continuous)
                            .fill(Color(achievement.color))
                            .frame(width: geo.size.width * achievement.progress, height: 7)
                            .animation(.easeInOut(duration: 0.5), value: achievement.progress)
                    }
                }
                .frame(height: 7)
                Text(achievement.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 1)
    }

    private var progressLabel: String {
        switch achievement.type {
        case .streak:
            return "\(Int(achievement.currentValue))/\(Int(achievement.targetValue)) days"
        case .production:
            return String(format: "%.0f/%.0fL", achievement.currentValue, achievement.targetValue)
        case .milestone:
            if achievement.targetValue > 20 {
                return String(format: "%.0f/%.0f kg", achievement.currentValue, achievement.targetValue)
            } else {
                return "\(Int(achievement.currentValue))/\(Int(achievement.targetValue))"
            }
        }
    }
}

// MARK: - Supporting Views

private struct SectionHeader: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(color)
    }
}

private struct FilterChip: View {
    let label: String
    let icon: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(label, systemImage: icon)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(selected ? Color("MifugoGreen") : Color(.systemBackground))
                .foregroundStyle(selected ? .white : .primary)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 1)
        }
    }
}

#Preview {
    NavigationStack {
        AchievementsView()
    }.environmentObject(AppViewModel())
}

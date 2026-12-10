// MifugoCare — HomeView.swift
// Dashboard home: 2-column grid linking to Tasks, Animals, Goals, Supplies
// Klaxon Digital · April 2026

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    
    private let twoColumns = [
        GridItem(.flexible(), spacing: Theme.Spacing.lg),
        GridItem(.flexible(), spacing: Theme.Spacing.lg)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.md) {
                    
                    // Greeting
                    GreetingHeader()
                        .padding(.horizontal, Theme.Spacing.xl)
                    
                    // Farm Status Section (Animals tile full width)
                    NavigationLink(destination: AnimalsView()) {
                        AnimalsDashboardTile()
                            .frame(minHeight: 100)
                            .gridCellColumns(2)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, Theme.Spacing.md)
                    .accessibilityLabel("View Animals")
                    .accessibilityHint("Opens the animals list")
                    
                    // Tasks Section (full width)
                    TasksDashboardTile()
                        .frame(minHeight: 160)
                        .padding(.horizontal, Theme.Spacing.md)
                    
                    // Supplies Section (full width)
                    NavigationLink(destination: SuppliesView()) {
                        SuppliesDashboardTile()
                    }
                    .buttonStyle(.plain)
                    .gridCellColumns(2)
                    .frame(minHeight: 100)
                    .padding(.horizontal, Theme.Spacing.md)
                    .accessibilityLabel("View Supplies")
                    .accessibilityHint("Opens the supplies inventory")

                    // Alerts Section (full width) — a card on Home
                    NavigationLink(destination: NotificationCentreView()) {
                        AlertsDashboardTile()
                    }
                    .buttonStyle(.plain)
                    .gridCellColumns(2)
                    .frame(minHeight: 100)
                    .padding(.horizontal, Theme.Spacing.md)
                    .accessibilityLabel("View Alerts")
                    .accessibilityHint("Opens the alerts list")

                    // Low Stock Alerts
                    if !vm.lowStockSupplies.isEmpty {
                        Link(destination: URL(string: "https://shop.mifugodigital.co.ke")!) {
                            LowStockDashboardTile()
                                .frame(minHeight: 100)
                                .padding(.horizontal, Theme.Spacing.md)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Low Stock Alerts - Shop Now")
                        .accessibilityHint("Opens the Mifugo Digital shop to reorder supplies")
                    }
                }
                .padding(.vertical, 0)
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
            .navigationTitle("MifugoCare")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Section Header

private struct SectionHeader: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.secondaryText)
                .font(.system(size: 14 * accessibility.fontSizeMultiplier))
            Text(title)
                .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.Spacing.md)
    }
}

// MARK: - Greeting Header (Fixed)

private struct GreetingHeader: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 0..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        default:      return "Good evening"
        }
    }
    
    private var streak: Int {
        vm.currentTaskStreak
    }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(greeting)
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                Text(vm.userName.isEmpty ? "Farmer" : vm.userName)
                    .font(.system(size: 22 * accessibility.fontSizeMultiplier, weight: .bold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
            }
            Spacer()
            if streak > 0 {
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(Theme.amber)
                        .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(streak) day\(streak == 1 ? "" : "s")")
                            .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .bold))
                            .foregroundStyle(Theme.amber)
                        Text("streak")
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.xs)
                .background(Theme.amber.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(greeting), \(vm.userName.isEmpty ? "Farmer" : vm.userName)")
        .accessibilityValue(streak > 0 ? "\(streak) day streak" : "")
    }
}

// MARK: - Tasks Tile (full width)

private struct TasksDashboardTile: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared

    private var todayTasks: [CareTask] {
        vm.tasks.filter { Calendar.current.isDateInToday($0.scheduledTime) }
    }
    private var completed: Int { todayTasks.filter { $0.status == .completed }.count }
    private var pending:   Int { todayTasks.filter { vm.effectiveStatus(for: $0) == .pending }.count }
    private var missed:    Int { todayTasks.filter { $0.status == .missed }.count }
    private var total:     Int { todayTasks.count }
    private var progress: Double { total == 0 ? 0 : Double(completed) / Double(total) }

    var body: some View {
        NavigationLink(destination: DailyTasksView()) {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.amber)
                    Text("Today's Tasks")
                        .font(.system(size: 19 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
                }

                HStack(spacing: Theme.Spacing.xl) {
                    ZStack {
                        Circle().stroke(Color(.systemFill), lineWidth: 9)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(progress == 1 ? Theme.green : Theme.amber,
                                    style: StrokeStyle(lineWidth: 9, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.6), value: progress)
                        VStack(spacing: Theme.Spacing.xxs) {
                            Text("\(completed)")
                                .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .bold))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                            Text("/ \(total)")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                        }
                    }
                    .frame(width: 80 * accessibility.fontSizeMultiplier, height: 80 * accessibility.fontSizeMultiplier)

                    HStack(spacing: Theme.Spacing.xl) {
                        TaskMiniStat(icon: "checkmark.circle.fill",
                                     color: Theme.green,
                                     value: completed,
                                     label: "Done",
                                     accessibility: accessibility)
                        TaskMiniStat(icon: "clock.fill",
                                     color: Theme.amber,
                                     value: pending,
                                     label: "Pending",
                                     accessibility: accessibility)
                        TaskMiniStat(icon: "xmark.circle.fill",
                                     color: Theme.red,
                                     value: missed,
                                     label: "Missed",
                                     accessibility: accessibility)
                    }
                }
            }
            .padding(Theme.Spacing.lg)
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Today's Tasks")
        .accessibilityValue("\(completed) of \(total) tasks completed, \(pending) pending, \(missed) missed")
    }
}

// MARK: - TaskMiniStat

private struct TaskMiniStat: View {
    let icon: String
    let color: Color
    let value: Int
    let label: String
    let accessibility: AccessibilityManager

    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: icon)
                    .foregroundStyle(accessibility.highContrastMode ? .white : color)
                    .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                Text("\(value)")
                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .bold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
            }
            Text(label)
                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - AnimalsDashboardTile

private struct AnimalsDashboardTile: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    
    private var healthyCount: Int { vm.animals.filter { $0.status == .healthy }.count }
    private var unwellCount: Int { vm.animals.filter { $0.status != .healthy }.count }
    
    var body: some View {
        NavigationLink(destination: AnimalsView()) {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                HStack {
                    Image(systemName: "hare.fill")
                        .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                    Text("Animals")
                        .font(.system(size: 19 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
                }
                
                HStack(spacing: Theme.Spacing.xl) {
                    AnimalStat(icon: "number.circle.fill",
                               color: accessibility.highContrastMode ? .white : Theme.primaryText,
                               value: vm.animals.count,
                               label: "Total",
                               accessibility: accessibility)
                    AnimalStat(icon: "checkmark.circle.fill",
                               color: Theme.green,
                               value: healthyCount,
                               label: "Healthy",
                               accessibility: accessibility)
                    AnimalStat(icon: "xmark.circle.fill",
                               color: Theme.red,
                               value: unwellCount,
                               label: "Unwell",
                               accessibility: accessibility)
                }
            }
            .padding(Theme.Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Animals")
        .accessibilityValue("\(vm.animals.count) total animals, \(healthyCount) healthy, \(unwellCount) unwell")
    }
}

// MARK: - AnimalStat (Fixed for proper font scaling)

private struct AnimalStat: View {
    let icon: String
    let color: Color
    let value: Int
    let label: String
    let accessibility: AccessibilityManager
    
    var body: some View {
        VStack(alignment: .center, spacing: Theme.Spacing.xs) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                .frame(height: 20 * accessibility.fontSizeMultiplier)
            
            Text("\(value)")
                .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .bold))
                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
            
            Text(label)
                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .medium))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Supplies Dashboard Tile

private struct SuppliesDashboardTile: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared

    private var lowCount: Int { vm.lowStockSupplies.count }
    private var totalCostThisMonth: Double {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        return vm.supplyUsage.filter { $0.date >= start }.reduce(0) { $0 + $1.totalCost }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            HStack {
                Image(systemName: "cart.fill")
                    .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.amber)
                Text("Supplies")
                    .font(.system(size: 19 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
            }

            VStack(spacing: Theme.Spacing.md) {
                HStack {
                    SupplyKPI(value: "\(vm.supplies.count)",
                              label: "Total Items",
                              valueColor: accessibility.highContrastMode ? .white : Theme.primaryText,
                              accessibility: accessibility)
                    SupplyKPI(value: "\(vm.supplies.count - lowCount)",
                              label: "Well Stocked",
                              valueColor: accessibility.highContrastMode ? .white : Theme.green,
                              accessibility: accessibility)
                }
                HStack {
                    SupplyKPI(value: "\(lowCount)",
                              label: "Low Stock",
                              valueColor: lowCount > 0 ? Theme.amber : (accessibility.highContrastMode ? .white : Theme.primaryText),
                              accessibility: accessibility)
                    SupplyKPI(value: "KES \(String(format: "%.0f", totalCostThisMonth))",
                              label: "This Month",
                              valueColor: accessibility.highContrastMode ? .white : Theme.primaryText,
                              accessibility: accessibility)
                }
            }
        }
        .padding(Theme.Spacing.lg)
        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
    }
}

// MARK: - SupplyKPI (Fixed for proper font scaling)

private struct SupplyKPI: View {
    let value: String
    let label: String
    var valueColor: Color
    let accessibility: AccessibilityManager

    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text(value)
                .font(.system(size: 18 * accessibility.fontSizeMultiplier, weight: .bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .medium))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Alerts Dashboard Tile

private struct AlertsDashboardTile: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared

    private var unreadCount: Int {
        vm.alerts.filter { !$0.isRead }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "bell.fill")
                    .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                Text("Alerts")
                    .font(.system(size: 19 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Spacer()
                if unreadCount > 0 {
                    Text("\(unreadCount) unread")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.red)
                        .clipShape(Capsule())
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
            }

            if vm.alerts.isEmpty {
                Text("No alerts — all caught up.")
                    .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            } else {
                ForEach(vm.alerts.prefix(3)) { alert in
                    HStack(spacing: 8) {
                        Image(systemName: alert.category.icon)
                            .font(.system(size: 13 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(alert.category.color)
                            .frame(width: 20, alignment: .center)
                        Text(alert.title)
                            .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .medium))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                            .lineLimit(1)
                        if !alert.isRead {
                            Circle()
                                .fill(Theme.red)
                                .frame(width: 6, height: 6)
                        }
                        Spacer()
                        Text(alert.date.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                    .padding(.vertical, Theme.Spacing.xxs)
                }

                if vm.alerts.count > 3 {
                    Text("+ \(vm.alerts.count - 3) more")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                }
            }
        }
        .padding(Theme.Spacing.lg)
        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
    }
}

// MARK: - Low Stock Alert Tile

private struct LowStockDashboardTile: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.amber)
                    .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                Text("Low Stock Alerts")
                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
            }

            ForEach(vm.lowStockSupplies.prefix(3)) { supply in
                HStack {
                    Text(supply.category.emoji)
                        .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                    Text(supply.name)
                        .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        .lineLimit(1)
                    Spacer()
                    Text("\(String(format: "%.0f", supply.currentStock)) \(supply.unitOfMeasure.displayName)")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(Theme.red)
                }
                .padding(.vertical, Theme.Spacing.xxs)
            }

            if vm.lowStockSupplies.count > 3 {
                Text("+ \(vm.lowStockSupplies.count - 3) more items low")
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.amber.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .stroke(Theme.amber.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Reusable Dashboard Tile (if needed elsewhere)

private struct DashboardTile<Footer: View>: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let icon: String
    let iconColor: Color
    let title: String
    let primaryValue: String
    let primaryLabel: String
    let badge: String?
    let badgeColor: Color
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(alignment: .top) {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: Theme.Radius.concentric(
                            outer: Theme.Radius.lg,
                            inset: Theme.Spacing.md
                        ),
                        style: .continuous
                    )
                        .fill(iconColor.opacity(0.12))
                        .frame(width: 36 * accessibility.fontSizeMultiplier, height: 36 * accessibility.fontSizeMultiplier)
                    Image(systemName: icon)
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : iconColor)
                }
                Spacer()
                if let badge {
                    Text(badge)
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .padding(.horizontal, Theme.Spacing.sm)
                        .padding(.vertical, 3)
                        .background(badgeColor.opacity(0.12))
                        .foregroundStyle(badgeColor)
                        .clipShape(Capsule())
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
                    .padding(.leading, Theme.Spacing.xxs)
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(primaryValue)
                    .font(.system(size: 22 * accessibility.fontSizeMultiplier, weight: .bold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Text(primaryLabel)
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            }

            Text(title)
                .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)

            footer
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
    }
}

#Preview {
    HomeView().environmentObject(AppViewModel())
}

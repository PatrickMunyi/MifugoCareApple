// MifugoCare — MonthlyOverviewView.swift
// Monthly summary dashboard with drill-down detail views
// Klaxon Digital · March 2026

import SwiftUI
import Charts

// MARK: - Main Monthly Overview

struct MonthlyOverviewView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @State private var displayMonth: Date = Date()
    @State private var drilldown: DrilldownDestination? = nil

    enum DrilldownDestination: Hashable {
        case tasks, animals, milk, supplies
    }

    private var stats: MonthlyStats { vm.monthlyStats(for: displayMonth) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
                    MonthPicker(date: $displayMonth)
                        .padding(.horizontal, Theme.Spacing.lg)

                    TaskSummaryCard(stats: stats)
                        .padding(.horizontal, Theme.Spacing.lg)
                        .onTapGesture { drilldown = .tasks }

                    AnimalSummaryCard(month: displayMonth)
                        .padding(.horizontal, Theme.Spacing.lg)
                        .onTapGesture { drilldown = .animals }

                    MilkSummaryCard(stats: stats)
                        .padding(.horizontal, Theme.Spacing.lg)
                        .onTapGesture { drilldown = .milk }

                    SupplySummaryCard(stats: stats)
                        .padding(.horizontal, Theme.Spacing.lg)
                        .onTapGesture { drilldown = .supplies }
                }
                .padding(.vertical, Theme.Spacing.xl)
            }
            .background(Theme.groupedBackground)
            .navigationTitle("Monthly Overview")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(item: $drilldown) { dest in
                switch dest {
                case .tasks:
                    TaskDetailView(month: displayMonth)
                case .animals:
                    AnimalDetailView(month: displayMonth)
                case .milk:
                    MilkDetailView(month: displayMonth)
                case .supplies:
                    SupplyDetailView(month: displayMonth)
                }
            }
        }
    }
}

// MARK: - Month Picker

struct MonthPicker: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Binding var date: Date
    private let formatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f
    }()

    var body: some View {
        HStack {
            Button {
                date = Calendar.current.date(byAdding: .month, value: -1, to: date) ?? date
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 22 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
            }
            .accessibilityLabel("Previous month")
            .accessibilityHint("Go to previous month")
            
            Spacer()
            
            Text(formatter.string(from: date))
                .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
            
            Spacer()
            
            Button {
                let next = Calendar.current.date(byAdding: .month, value: 1, to: date) ?? date
                if next <= Date() { date = next }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 22 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
            }
            .opacity(isCurrentMonth ? 0.3 : 1.0)
            .disabled(isCurrentMonth)
            .accessibilityLabel("Next month")
            .accessibilityHint("Go to next month")
        }
    }

    private var isCurrentMonth: Bool {
        Calendar.current.isDate(date, equalTo: Date(), toGranularity: .month)
    }
}

// MARK: - Summary Card Shell

private struct SummaryCard<Content: View>: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let icon: String
    let iconColor: Color
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: icon)
                    .foregroundStyle(accessibility.highContrastMode ? .white : iconColor)
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                Text(title)
                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
            }
            content()
        }
        .padding(Theme.Spacing.lg)
        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
        .contentShape(Rectangle())
    }
}

// MARK: - Task Summary Card

private struct TaskSummaryCard: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let stats: MonthlyStats

    private var pending: Int { stats.totalTasks - stats.completedTasks - stats.missedTasks }

    var body: some View {
        SummaryCard(icon: "checkmark.circle.fill", iconColor: Theme.green, title: "Tasks") {
            HStack(spacing: 0) {
                MiniStat(value: "\(stats.totalTasks)", label: "Total", color: Theme.primaryText, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(stats.completedTasks)", label: "Done", color: Theme.green, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(stats.missedTasks)", label: "Missed", color: Theme.red, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(pending)", label: "Pending", color: Theme.amber, accessibility: accessibility)
            }

            GeometryReader { geo in
                let rate = stats.completionRate
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(Theme.groupedBackground)
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(rate >= 0.8 ? Theme.green : Theme.amber)
                        .frame(width: geo.size.width * CGFloat(rate), height: 8)
                        .animation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.5), value: rate)
                }
            }
            .frame(height: 8)

            Text("\(Int(stats.completionRate * 100))% completion rate")
                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tasks summary")
        .accessibilityValue("\(stats.completedTasks) of \(stats.totalTasks) tasks completed, \(stats.missedTasks) missed, \(pending) pending")
    }
}

// MARK: - Animal Summary Card

private struct AnimalSummaryCard: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let month: Date

    private var byStage: [(AnimalStage, Int)] {
        AnimalStage.allCases.compactMap { stage in
            let count = vm.animals.filter { $0.stage == stage }.count
            return count > 0 ? (stage, count) : nil
        }
    }
    private var illCount: Int {
        vm.animals.filter { $0.status != .healthy && $0.status != .culled && $0.status != .sold }.count
    }

    var body: some View {
        SummaryCard(icon: "hare.fill", iconColor: Theme.amber, title: "Animals") {
            HStack(spacing: 0) {
                MiniStat(value: "\(vm.animals.count)", label: "Total", color: Theme.primaryText, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(vm.activeAnimals.count)", label: "Healthy", color: Theme.green, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(illCount)", label: "Ill", color: illCount > 0 ? Theme.red : Theme.secondaryText, accessibility: accessibility)
            }

            if !byStage.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Spacing.xs) {
                        ForEach(byStage, id: \.0) { stage, count in
                            HStack(spacing: Theme.Spacing.xs) {
                                Text(stage.emoji)
                                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                Text("\(count) \(stage.displayName)")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            }
                            .padding(.horizontal, Theme.Spacing.sm)
                            .padding(.vertical, Theme.Spacing.xs)
                            .background(accessibility.highContrastMode ? Theme.darkGreen.opacity(0.5) : Theme.elevatedBackground)
                            .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Animals summary")
        .accessibilityValue("\(vm.animals.count) total animals, \(vm.activeAnimals.count) healthy, \(illCount) ill")
    }
}

// MARK: - Milk Summary Card

private struct MilkSummaryCard: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let stats: MonthlyStats

    private var peakDay: DailyMilk? { stats.dailyMilk.max(by: { $0.volume < $1.volume }) }
    private var daysWithMilk: Int { stats.dailyMilk.filter { $0.volume > 0 }.count }
    private var avgPerDay: Double { daysWithMilk > 0 ? stats.totalMilkLitres / Double(daysWithMilk) : 0 }

    var body: some View {
        SummaryCard(icon: "drop.fill", iconColor: Theme.blue, title: "Milk Production") {
            HStack(spacing: 0) {
                MiniStat(value: String(format: "%.1fL", stats.totalMilkLitres), label: "Total", color: Theme.blue, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: String(format: "%.1fL", avgPerDay), label: "Avg/Day", color: Theme.primaryText, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(daysWithMilk)", label: "Days", color: Theme.primaryText, accessibility: accessibility)
                if let peak = peakDay {
                    Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                    MiniStat(value: "Day \(peak.day)", label: "Peak", color: Theme.blue, accessibility: accessibility)
                }
            }

            if stats.dailyMilk.contains(where: { $0.volume > 0 }) {
                MiniSparkline(data: stats.dailyMilk.map(\.volume), color: Theme.blue, accessibility: accessibility)
                    .frame(height: 36)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Milk production summary")
        .accessibilityValue("\(String(format: "%.1f", stats.totalMilkLitres)) litres total, averaging \(String(format: "%.1f", avgPerDay)) litres per day")
    }
}

// MARK: - Supply Summary Card

private struct SupplySummaryCard: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let stats: MonthlyStats

    var body: some View {
        SummaryCard(icon: "cart.fill", iconColor: Theme.amber, title: "Supplies") {
            HStack(spacing: 0) {
                MiniStat(value: "KES \(Int(stats.totalSupplyCost))", label: "Spent", color: Theme.amber, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(vm.supplies.count)", label: "Items", color: Theme.primaryText, accessibility: accessibility)
                Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                MiniStat(value: "\(vm.lowStockSupplies.count)", label: "Low Stock", color: vm.lowStockSupplies.isEmpty ? Theme.green : Theme.red, accessibility: accessibility)
            }

            if !stats.topSupplies.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Spacing.xs) {
                        ForEach(stats.topSupplies.prefix(4)) { s in
                            Text("\(s.category.emoji) \(s.supplyName)")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .background(Theme.amber.opacity(0.1))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.amber)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Supplies summary")
        .accessibilityValue("KES \(Int(stats.totalSupplyCost)) spent on supplies, \(vm.lowStockSupplies.count) items low on stock")
    }
}

// MARK: - Shared Mini Widgets

private struct MiniStat: View {
    let value: String
    let label: String
    let color: Color
    let accessibility: AccessibilityManager
    
    var body: some View {
        VStack(spacing: Theme.Spacing.xxs) {
            Text(value)
                .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .bold, design: .rounded))
                .foregroundStyle(accessibility.highContrastMode ? .white : color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MiniSparkline: View {
    let data: [Double]
    let color: Color
    let accessibility: AccessibilityManager
    
    var body: some View {
        let maxVal = data.max() ?? 1
        GeometryReader { geo in
            let w = geo.size.width / CGFloat(max(data.count, 1))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(data.enumerated()), id: \.offset) { _, v in
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(v > 0 ? color.opacity(0.7) : Theme.groupedBackground)
                        .frame(width: max(w - 2, 2), height: maxVal > 0 ? max(3, CGFloat(v / maxVal) * geo.size.height) : 3)
                }
            }
        }
    }
}

// MARK: - DRILL-DOWN: Tasks

struct TaskDetailView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let month: Date

    private var cal: Calendar { .current }
    private var comps: DateComponents { cal.dateComponents([.year, .month], from: month) }

    private var monthTasks: [CareTask] {
        vm.tasks.filter {
            let tc = cal.dateComponents([.year, .month], from: $0.scheduledTime)
            return tc.year == comps.year && tc.month == comps.month
        }
    }
    private var completed: [CareTask] { monthTasks.filter { $0.status == .completed } }
    private var missed:    [CareTask] { monthTasks.filter { $0.status == .missed } }
    private var pending:   [CareTask] { monthTasks.filter { $0.status == .pending || $0.status == .future } }

    private var byTaskType: [(String, Int, Int)] {
        let grouped = Dictionary(grouping: monthTasks) { task in
            vm.taskType(for: task)?.name ?? "Other"
        }
        return grouped.compactMap { typeName, tasks in
            let done = tasks.filter { $0.status == .completed }.count
            return (typeName, done, tasks.count)
        }.sorted { $0.2 > $1.2 }
    }

    private var byWeekday: [(String, Double)] {
        let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return days.enumerated().map { idx, name in
            let dayTasks = monthTasks.filter { cal.component(.weekday, from: $0.scheduledTime) == idx + 1 }
            let doneTasks = dayTasks.filter { $0.status == .completed }
            let rate = dayTasks.isEmpty ? 0.0 : Double(doneTasks.count) / Double(dayTasks.count)
            return (name, rate)
        }
    }

    private var rate: Double {
        monthTasks.isEmpty ? 0 : Double(completed.count) / Double(monthTasks.count)
    }
    
    private var hasMissedTasks: Bool { !missed.isEmpty }
    private var missedTasksList: [CareTask] {
        Array(missed.sorted { $0.scheduledTime > $1.scheduledTime }.prefix(10))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                completionHeaderSection
                
                if !byTaskType.isEmpty {
                    taskTypeSection
                }

                weekdayCompletionSection

                if hasMissedTasks {
                    missedTasksSection
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.groupedBackground)
        .navigationTitle("Tasks")
        .navigationBarTitleDisplayMode(.large)
    }
    
    private var completionHeaderSection: some View {
        HStack(spacing: Theme.Spacing.xl) {
            CompletionRing(rate: rate, accessibility: accessibility)
                .frame(width: 100, height: 100)
            
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                LabeledCounter(value: monthTasks.count, label: "Total Tasks", color: Theme.primaryText, accessibility: accessibility)
                LabeledCounter(value: completed.count, label: "Completed", color: Theme.green, accessibility: accessibility)
                LabeledCounter(value: missed.count, label: "Missed", color: Theme.red, accessibility: accessibility)
                LabeledCounter(value: pending.count, label: "Pending", color: Theme.amber, accessibility: accessibility)
            }
            Spacer()
        }
        .detailCard()
    }
    
    private var taskTypeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            DetailSectionHeader(title: "By Task Type", accessibility: accessibility)
            
            ForEach(byTaskType, id: \.0) { typeName, done, total in
                taskTypeRow(typeName: typeName, done: done, total: total)
            }
        }
        .detailCard()
    }
    
    private func taskTypeRow(typeName: String, done: Int, total: Int) -> some View {
        VStack(spacing: Theme.Spacing.xs) {
            HStack {
                Label(typeName, systemImage: iconForTaskType(typeName))
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(colorForTaskType(typeName))
                
                Spacer()
                Text("\(done)/\(total)")
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium, design: .monospaced))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            }
            ProgressBar(fraction: total > 0 ? Double(done) / Double(total) : 0, color: colorForTaskType(typeName), accessibility: accessibility)
        }
    }
    
    private var weekdayCompletionSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            DetailSectionHeader(title: "Completion by Day of Week", accessibility: accessibility)
            
            HStack(alignment: .bottom, spacing: Theme.Spacing.xs) {
                ForEach(byWeekday, id: \.0) { day, dayRate in
                    weekdayBar(day: day, rate: dayRate)
                }
            }
            .frame(height: 110)
        }
        .detailCard()
    }
    
    private func weekdayBar(day: String, rate: Double) -> some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text("\(Int(rate * 100))%")
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            
            RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                .fill(rate >= 0.8 ? Theme.green : rate >= 0.5 ? Theme.amber : Theme.red)
                .frame(height: max(4, CGFloat(rate) * 80))
            
            Text(day)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var missedTasksSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            DetailSectionHeader(title: "Missed Tasks (\(missed.count))", accessibility: accessibility)
            
            ForEach(Array(missedTasksList.enumerated()), id: \.element.id) { index, task in
                missedTaskRow(task: task, isLast: index == missedTasksList.count - 1)
            }
            
            if missed.count > 10 {
                Text("+ \(missed.count - 10) more")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    .padding(.top, Theme.Spacing.xs)
            }
        }
        .detailCard()
    }
    
    @ViewBuilder
    private func missedTaskRow(task: CareTask, isLast: Bool) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
            HStack {
                let taskTypeName = vm.taskType(for: task)?.name ?? "Task"
                Text(taskTypeName)
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                
                Spacer()
                
                Text(task.scheduledTime, style: .date)
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(Theme.red)
            }
            
            if let animal = vm.animals.first(where: { $0.id == task.animalId }) {
                Text(animal.name)
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            }
        }
        .padding(.vertical, Theme.Spacing.xxs)
        
        if !isLast {
            Divider()
        }
    }
    
    private func iconForTaskType(_ typeName: String) -> String {
        let lowercased = typeName.lowercased()
        if lowercased.contains("vaccination") { return "syringe.fill" }
        if lowercased.contains("health") { return "heart.fill" }
        if lowercased.contains("feeding") { return "fork.knife" }
        if lowercased.contains("milking") { return "drop.fill" }
        if lowercased.contains("medication") { return "pills.fill" }
        if lowercased.contains("breeding") { return "heart.circle.fill" }
        if lowercased.contains("weighing") { return "scalemass.fill" }
        if lowercased.contains("deworming") { return "ant.fill" }
        return "checkmark.circle.fill"
    }
    
    private func colorForTaskType(_ typeName: String) -> Color {
        let lowercased = typeName.lowercased()
        if lowercased.contains("vaccination") { return Theme.blue }
        if lowercased.contains("health") { return Theme.red }
        if lowercased.contains("feeding") { return Theme.green }
        if lowercased.contains("milking") { return Theme.blue }
        if lowercased.contains("medication") { return Theme.amber }
        if lowercased.contains("breeding") { return .pink }
        if lowercased.contains("weighing") { return Theme.green }
        if lowercased.contains("deworming") { return Theme.blue }
        return Theme.amber
    }
}

// MARK: - DRILL-DOWN: Animals

struct AnimalDetailView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let month: Date

    private var cal: Calendar { .current }
    private var comps: DateComponents { cal.dateComponents([.year, .month], from: month) }

    private func taskCounts(for animalId: String) -> (Int, Int) {
        let all = vm.tasks.filter {
            $0.animalId == animalId &&
            cal.dateComponents([.year, .month], from: $0.scheduledTime) == comps
        }
        return (all.filter { $0.status == .completed }.count, all.count)
    }

    private func milkTotal(for animalId: String) -> Double {
        vm.milkRecords.filter {
            $0.animalId == animalId &&
            cal.dateComponents([.year, .month], from: $0.date) == comps
        }.reduce(0) { $0 + $1.volumeLitres }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    DetailSectionHeader(title: "Herd Status", accessibility: accessibility)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.md) {
                        ForEach(AnimalStatus.allCases) { status in
                            let count = vm.animals.filter { $0.status == status }.count
                            if count > 0 {
                                HStack {
                                    Circle().fill(colorForStatus(status)).frame(width: 8, height: 8)
                                    Text(status.displayName)
                                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    Spacer()
                                    Text("\(count)")
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium, design: .monospaced))
                                }
                                .padding(Theme.Spacing.md)
                                .background(accessibility.highContrastMode ? Theme.darkGreen.opacity(0.5) : Theme.elevatedBackground)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                            }
                        }
                    }
                }
                .detailCard()

                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    DetailSectionHeader(title: "By Stage", accessibility: accessibility)
                    ForEach(AnimalStage.allCases) { stage in
                        let animals = vm.animals.filter { $0.stage == stage }
                        if !animals.isEmpty {
                            HStack {
                                Text(stage.emoji)
                                    .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                                Text(stage.displayName)
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                                Spacer()
                                Text("\(animals.count)")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .bold, design: .monospaced))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                            }
                        }
                    }
                }
                .detailCard()

                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    DetailSectionHeader(title: "Activity This Month", accessibility: accessibility)
                    ForEach(vm.animals) { animal in
                        let (done, total) = taskCounts(for: animal.id)
                        let milk = milkTotal(for: animal.id)
                        HStack(spacing: Theme.Spacing.md) {
                            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                                HStack(spacing: Theme.Spacing.xs) {
                                    Text(animal.stage.emoji)
                                        .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                                    Text(animal.name)
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                }
                                Text(animal.breed)
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                            Spacer()
                            if milk > 0 {
                                Label(String(format: "%.1fL", milk), systemImage: "drop.fill")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(Theme.blue)
                            }
                            VStack(alignment: .trailing, spacing: Theme.Spacing.xxs) {
                                Text("\(done)/\(total)")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .bold, design: .monospaced))
                                    .foregroundStyle(total == 0 ? Theme.secondaryText : done == total ? Theme.green : Theme.amber)
                                Text("tasks")
                                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                        }
                        .padding(.vertical, Theme.Spacing.xs)
                        if animal.id != vm.animals.last?.id { Divider() }
                    }
                }
                .detailCard()
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.groupedBackground)
        .navigationTitle("Animals")
        .navigationBarTitleDisplayMode(.large)
    }

    private func colorForStatus(_ status: AnimalStatus) -> Color {
        switch status {
        case .healthy:              return Theme.green
        case .illWithTreatment:     return Theme.amber
        case .illWithoutTreatment:  return Theme.red
        case .culled, .sold:        return Theme.secondaryText
        }
    }
}

// MARK: - DRILL-DOWN: Milk

struct MilkDetailView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let month: Date

    private var cal: Calendar { .current }
    private var comps: DateComponents { cal.dateComponents([.year, .month], from: month) }

    private var monthRecords: [MilkRecord] {
        vm.milkRecords.filter { cal.dateComponents([.year, .month], from: $0.date) == comps }
    }
    private var daily: [DailyMilk] { vm.monthlyStats(for: month).dailyMilk }
    private var total: Double       { monthRecords.reduce(0) { $0 + $1.volumeLitres } }
    private var morningTotal: Double { monthRecords.filter { $0.session == .morning }.reduce(0) { $0 + $1.volumeLitres } }
    private var eveningTotal: Double { monthRecords.filter { $0.session == .evening }.reduce(0) { $0 + $1.volumeLitres } }
    private var peakDay: DailyMilk? { daily.max(by: { $0.volume < $1.volume }) }
    private var daysRecorded: Int    { daily.filter { $0.volume > 0 }.count }

    private var byAnimal: [(Animal, Double)] {
        vm.animals.compactMap { animal in
            let vol = monthRecords.filter { $0.animalId == animal.id }.reduce(0) { $0 + $1.volumeLitres }
            return vol > 0 ? (animal, vol) : nil
        }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                HStack(spacing: 0) {
                    MiniStat(value: String(format: "%.1fL", total), label: "Total", color: Theme.blue, accessibility: accessibility)
                    Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                    MiniStat(value: String(format: "%.1fL", daysRecorded > 0 ? total / Double(daysRecorded) : 0), label: "Avg/Day", color: Theme.primaryText, accessibility: accessibility)
                    Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                    MiniStat(value: "\(daysRecorded)", label: "Days", color: Theme.primaryText, accessibility: accessibility)
                    if let peak = peakDay {
                        Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                        MiniStat(value: String(format: "%.1fL", peak.volume), label: "Peak Day \(peak.day)", color: Theme.blue, accessibility: accessibility)
                    }
                }
                .detailCard()

                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    DetailSectionHeader(title: "Morning vs Evening", accessibility: accessibility)
                    HStack(spacing: Theme.Spacing.md) {
                        SessionPill(label: "🌅 Morning", value: morningTotal, total: total, color: Theme.amber, accessibility: accessibility)
                        SessionPill(label: "🌙 Evening", value: eveningTotal, total: total, color: Theme.blue, accessibility: accessibility)
                    }
                }
                .detailCard()

                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    DetailSectionHeader(title: "Daily Production", accessibility: accessibility)
                    if #available(iOS 17.0, *) {
                        Chart(daily) { point in
                            BarMark(x: .value("Day", "\(point.day)"), y: .value("Litres", point.volume))
                                .foregroundStyle(point.volume > 0 ? Theme.blue.gradient : Theme.groupedBackground.gradient)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                        }
                        .chartYAxis { AxisMarks(position: .leading) }
                        .chartXAxis { AxisMarks(values: .stride(by: 5)) { AxisValueLabel() } }
                        .frame(height: 160)
                    } else {
                        MiniSparkline(data: daily.map(\.volume), color: Theme.blue, accessibility: accessibility).frame(height: 100)
                    }
                }
                .detailCard()

                if !byAnimal.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        DetailSectionHeader(title: "By Animal", accessibility: accessibility)
                        ForEach(byAnimal, id: \.0.id) { animal, vol in
                            let frac = total > 0 ? vol / total : 0
                            VStack(spacing: Theme.Spacing.xs) {
                                HStack {
                                    Text(animal.stage.emoji)
                                        .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                                    Text(animal.name)
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                                    Spacer()
                                    Text(String(format: "%.1fL  (%d%%)", vol, Int(frac * 100)))
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium, design: .monospaced))
                                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                }
                                ProgressBar(fraction: frac, color: Theme.blue, accessibility: accessibility)
                            }
                        }
                    }
                    .detailCard()
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.groupedBackground)
        .navigationTitle("Milk Production")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - DRILL-DOWN: Supplies

struct SupplyDetailView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let month: Date

    private var cal: Calendar { .current }
    private var comps: DateComponents { cal.dateComponents([.year, .month], from: month) }
    private var stats: MonthlyStats { vm.monthlyStats(for: month) }

    private var monthRestocks: [SupplyRestock] {
        vm.supplyRestocks.filter { cal.dateComponents([.year, .month], from: $0.date) == comps }
    }
    private var restockTotal: Double { monthRestocks.reduce(0) { $0 + $1.totalCost } }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                HStack(spacing: 0) {
                    MiniStat(value: "KES \(Int(stats.totalSupplyCost))", label: "Consumed", color: Theme.amber, accessibility: accessibility)
                    Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                    MiniStat(value: "KES \(Int(restockTotal))", label: "Restocked", color: Theme.green, accessibility: accessibility)
                    Divider().frame(height: 36).padding(.horizontal, Theme.Spacing.md)
                    MiniStat(value: "\(vm.lowStockSupplies.count)", label: "Low Stock", color: vm.lowStockSupplies.isEmpty ? Theme.green : Theme.red, accessibility: accessibility)
                }
                .detailCard()

                if !stats.topSupplies.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        DetailSectionHeader(title: "Spend by Supply", accessibility: accessibility)
                        ForEach(stats.topSupplies) { s in
                            let frac = stats.totalSupplyCost > 0 ? s.totalCost / stats.totalSupplyCost : 0
                            VStack(spacing: Theme.Spacing.xs) {
                                HStack {
                                    Text(s.category.emoji)
                                        .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                                    Text(s.supplyName)
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: Theme.Spacing.xxs) {
                                        Text("KES \(Int(s.totalCost))")
                                            .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium, design: .monospaced))
                                        Text("\(String(format: "%.1f", s.totalQty)) units · \(s.taskCount) tasks")
                                            .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                    }
                                }
                                ProgressBar(fraction: frac, color: Theme.amber, accessibility: accessibility)
                            }
                        }
                    }
                    .detailCard()
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    DetailSectionHeader(title: "Current Inventory", accessibility: accessibility)
                    ForEach(vm.supplies.sorted { ($0.isLowStock ? 0 : 1) < ($1.isLowStock ? 0 : 1) }) { supply in
                        HStack {
                            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                                HStack(spacing: Theme.Spacing.xs) {
                                    Text(supply.category.emoji)
                                        .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                                    Text(supply.name)
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                    if supply.isLowStock {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .font(.system(size: 11 * accessibility.fontSizeMultiplier))
                                            .foregroundStyle(Theme.red)
                                    }
                                }
                                Text("Reorder at \(String(format: "%.0f", supply.reorderLevel)) \(supply.unitOfMeasure.displayName)")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: Theme.Spacing.xxs) {
                                Text("\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName)")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .bold, design: .monospaced))
                                    .foregroundStyle(supply.isLowStock ? Theme.red : Theme.green)
                                Text("KES \(String(format: "%.2f", supply.unitCost))/\(supply.unitOfMeasure.displayName)")
                                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                        }
                        .padding(.vertical, 3)
                        if supply.id != vm.supplies.last?.id { Divider() }
                    }
                }
                .detailCard()

                if !monthRestocks.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        DetailSectionHeader(title: "Restocks This Month (\(monthRestocks.count))", accessibility: accessibility)
                        ForEach(monthRestocks.sorted { $0.date > $1.date }) { r in
                            let supplyName = vm.supplies.first { $0.id == r.supplyId }?.name ?? "Unknown"
                            HStack {
                                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                                    Text(supplyName)
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                    Text(r.date, style: .date)
                                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: Theme.Spacing.xxs) {
                                    Text("KES \(String(format: "%.2f", r.totalCost))")
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Theme.green)
                                    Text("+\(String(format: "%.1f", r.quantityAdded)) @ KES \(String(format: "%.2f", r.unitCostAtRestock))")
                                        .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                }
                            }
                            .padding(.vertical, 3)
                            if r.id != monthRestocks.sorted(by: { $0.date > $1.date }).last?.id { Divider() }
                        }
                    }
                    .detailCard()
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.groupedBackground)
        .navigationTitle("Supplies")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Shared Detail Components

private struct DetailSectionHeader: View {
    let title: String
    let accessibility: AccessibilityManager
    
    var body: some View {
        Text(title)
            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .semibold))
            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            .textCase(.uppercase)
            .tracking(0.5)
    }
}

private struct ProgressBar: View {
    let fraction: Double
    let color: Color
    let accessibility: AccessibilityManager
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                    .fill(Theme.groupedBackground)
                    .frame(height: 6)
                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(max(0, min(1, fraction))), height: 6)
                    .animation(accessibility.reduceMotion ? nil : .easeInOut, value: fraction)
            }
        }
        .frame(height: 6)
    }
}

private struct LabeledCounter: View {
    let value: Int
    let label: String
    let color: Color
    let accessibility: AccessibilityManager
    
    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Text("\(value)")
                .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .bold, design: .rounded))
                .foregroundStyle(accessibility.highContrastMode ? .white : color)
                .frame(minWidth: 32, alignment: .leading)
            Text(label)
                .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
    }
}

private struct CompletionRing: View {
    let rate: Double
    let accessibility: AccessibilityManager
    
    var body: some View {
        ZStack {
            Circle().stroke(Theme.groupedBackground, lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(rate))
                .stroke(
                    rate >= 0.8 ? Theme.green : Theme.amber,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.7), value: rate)
            VStack(spacing: 0) {
                Text("\(Int(rate * 100))%")
                    .font(.system(size: 18 * accessibility.fontSizeMultiplier, weight: .bold, design: .rounded))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Text("done")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            }
        }
    }
}

private struct SessionPill: View {
    let label: String
    let value: Double
    let total: Double
    let color: Color
    let accessibility: AccessibilityManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(label)
                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            Text(String(format: "%.1fL", value))
                .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .bold))
                .foregroundStyle(accessibility.highContrastMode ? .white : color)
            Text(total > 0 ? "\(Int(value / total * 100))%" : "—")
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
}

private extension View {
    func detailCard() -> some View {
        self
            .padding(Theme.Spacing.lg)
            .background(AccessibilityManager.shared.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
    }
}

#Preview {
    MonthlyOverviewView().environmentObject(AppViewModel())
}

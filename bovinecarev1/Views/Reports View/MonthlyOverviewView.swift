// MifugoCare — MonthlyOverviewView.swift
// Monthly summary dashboard with drill-down detail views
// Klaxon Digital · March 2026

import SwiftUI
import Charts

// MARK: - Main Monthly Overview

struct MonthlyOverviewView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var displayMonth: Date = Date()
    @State private var drilldown: DrilldownDestination? = nil

    enum DrilldownDestination: Hashable {
        case tasks, animals, milk, supplies
    }

    private var stats: MonthlyStats { vm.monthlyStats(for: displayMonth) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    MonthPicker(date: $displayMonth)
                        .padding(.horizontal)

                    TaskSummaryCard(stats: stats)
                        .padding(.horizontal)
                        .onTapGesture { drilldown = .tasks }

                    AnimalSummaryCard(month: displayMonth)
                        .padding(.horizontal)
                        .onTapGesture { drilldown = .animals }

                    MilkSummaryCard(stats: stats)
                        .padding(.horizontal)
                        .onTapGesture { drilldown = .milk }

                    SupplySummaryCard(stats: stats)
                        .padding(.horizontal)
                        .onTapGesture { drilldown = .supplies }
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Monthly Overview")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(item: $drilldown) { dest in
                switch dest {
                case .tasks:    TaskDetailView(month: displayMonth)
                case .animals:  AnimalDetailView(month: displayMonth)
                case .milk:     MilkDetailView(month: displayMonth)
                case .supplies: SupplyDetailView(month: displayMonth)
                }
            }
        }
    }
}

// MARK: - Month Picker

struct MonthPicker: View {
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
                    .font(.title2)
                    .foregroundStyle(Color("MifugoGreen"))
            }
            Spacer()
            Text(formatter.string(from: date))
                .font(.system(size: 18, weight: .semibold))
            Spacer()
            Button {
                let next = Calendar.current.date(byAdding: .month, value: 1, to: date) ?? date
                if next <= Date() { date = next }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Color("MifugoGreen"))
            }
            .opacity(isCurrentMonth ? 0.3 : 1.0)
            .disabled(isCurrentMonth)
        }
    }

    private var isCurrentMonth: Bool {
        Calendar.current.isDate(date, equalTo: Date(), toGranularity: .month)
    }
}

// MARK: - Summary Card Shell

private struct SummaryCard<Content: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(iconColor)
                    .font(.system(size: 15, weight: .semibold))
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
            content()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
        .contentShape(Rectangle())
    }
}

// MARK: - Task Summary Card

private struct TaskSummaryCard: View {
    let stats: MonthlyStats

    private var pending: Int { stats.totalTasks - stats.completedTasks - stats.missedTasks }

    var body: some View {
        SummaryCard(icon: "checkmark.circle.fill", iconColor: Color("MifugoGreen"), title: "Tasks") {
            HStack(spacing: 0) {
                MiniStat(value: "\(stats.totalTasks)",     label: "Total",   color: .primary)
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(stats.completedTasks)", label: "Done",    color: Color("MifugoGreen"))
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(stats.missedTasks)",    label: "Missed",  color: Color("MifugoRed"))
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(pending)",              label: "Pending", color: Color("MifugoOrange"))
            }

            GeometryReader { geo in
                let rate = stats.completionRate
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(Color(.systemGroupedBackground)).frame(height: 8)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(rate >= 0.8 ? Color("MifugoGreen") : Color("MifugoOrange"))
                        .frame(width: geo.size.width * CGFloat(rate), height: 8)
                        .animation(.easeInOut(duration: 0.5), value: rate)
                }
            }
            .frame(height: 8)

            Text("\(Int(stats.completionRate * 100))% completion rate")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Animal Summary Card

private struct AnimalSummaryCard: View {
    @EnvironmentObject var vm: AppViewModel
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
        SummaryCard(icon: "hare.fill", iconColor: .brown, title: "Animals") {
            HStack(spacing: 0) {
                MiniStat(value: "\(vm.animals.count)",       label: "Total",   color: .primary)
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(vm.activeAnimals.count)", label: "Healthy", color: Color("MifugoGreen"))
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(illCount)", label: "Ill",color: illCount > 0 ? Color("MifugoRed") : .secondary)

            }

            if !byStage.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(byStage, id: \.0) { stage, count in
                            HStack(spacing: 4) {
                                Text(stage.emoji).font(.caption2)
                                Text("\(count) \(stage.displayName)")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Color(.systemGroupedBackground))
                            .cornerRadius(20)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Milk Summary Card

private struct MilkSummaryCard: View {
    let stats: MonthlyStats

    private var peakDay: DailyMilk? { stats.dailyMilk.max(by: { $0.volume < $1.volume }) }
    private var daysWithMilk: Int { stats.dailyMilk.filter { $0.volume > 0 }.count }
    private var avgPerDay: Double { daysWithMilk > 0 ? stats.totalMilkLitres / Double(daysWithMilk) : 0 }

    var body: some View {
        SummaryCard(icon: "drop.fill", iconColor: .cyan, title: "Milk Production") {
            HStack(spacing: 0) {
                MiniStat(value: String(format: "%.1fL", stats.totalMilkLitres), label: "Total",    color: .cyan)
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: String(format: "%.1fL", avgPerDay),             label: "Avg/Day",  color: .primary)
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(daysWithMilk)",                              label: "Days",     color: .primary)
                if let peak = peakDay {
                    Divider().frame(height: 36).padding(.horizontal, 12)
                    MiniStat(value: "Day \(peak.day)", label: "Peak", color: .cyan)
                }
            }

            if stats.dailyMilk.contains(where: { $0.volume > 0 }) {
                MiniSparkline(data: stats.dailyMilk.map(\.volume), color: .cyan)
                    .frame(height: 36)
            }
        }
    }
}

// MARK: - Supply Summary Card

private struct SupplySummaryCard: View {
    @EnvironmentObject var vm: AppViewModel
    let stats: MonthlyStats

    var body: some View {
        SummaryCard(icon: "cart.fill", iconColor: Color("MifugoOrange"), title: "Supplies") {
            HStack(spacing: 0) {
                MiniStat(value: "KSh \(Int(stats.totalSupplyCost))", label: "Spent", color: Color("MifugoOrange"))
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(vm.supplies.count)", label: "Items", color: .primary)
                Divider().frame(height: 36).padding(.horizontal, 12)
                MiniStat(value: "\(vm.lowStockSupplies.count)", label: "Low Stock",
                         color: vm.lowStockSupplies.isEmpty ? Color("MifugoGreen") : Color("MifugoRed"))
            }

            if !stats.topSupplies.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(stats.topSupplies.prefix(4)) { s in
                            Text("\(s.category.emoji) \(s.supplyName)")
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color("MifugoOrange").opacity(0.1))
                                .foregroundStyle(Color("MifugoOrange"))
                                .cornerRadius(20)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Shared Mini Widgets

private struct MiniStat: View {
    let value: String
    let label: String
    let color: Color
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MiniSparkline: View {
    let data: [Double]
    let color: Color
    var body: some View {
        let maxVal = data.max() ?? 1
        GeometryReader { geo in
            let w = geo.size.width / CGFloat(max(data.count, 1))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(data.enumerated()), id: \.offset) { _, v in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(v > 0 ? color.opacity(0.7) : Color(.systemGroupedBackground))
                        .frame(width: max(w - 2, 2), height: maxVal > 0 ? max(3, CGFloat(v / maxVal) * geo.size.height) : 3)
                }
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - DRILL-DOWN: Tasks
// ─────────────────────────────────────────────────────────────────────────────

struct TaskDetailView: View {
    @EnvironmentObject var vm: AppViewModel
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

    private var byCategory: [(TaskCategory, Int, Int)] {
        TaskCategory.allCases.compactMap { cat in
            let all  = monthTasks.filter { vm.taskType(for: $0)?.category == cat }
            let done = all.filter { $0.status == .completed }.count
            return all.isEmpty ? nil : (cat, done, all.count)
        }
    }

    private var byWeekday: [(String, Double)] {
        let days = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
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

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // Completion ring + headline
                HStack(spacing: 24) {
                    CompletionRing(rate: rate).frame(width: 100, height: 100)
                    VStack(alignment: .leading, spacing: 10) {
                        LabeledCounter(value: monthTasks.count, label: "Total Tasks", color: .primary)
                        LabeledCounter(value: completed.count,  label: "Completed",   color: Color("MifugoGreen"))
                        LabeledCounter(value: missed.count,     label: "Missed",      color: Color("MifugoRed"))
                        LabeledCounter(value: pending.count,    label: "Pending",     color: Color("MifugoOrange"))
                    }
                    Spacer()
                }
                .detailCard()

                // By category
                if !byCategory.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        DetailSectionHeader(title: "By Category")
                        ForEach(byCategory, id: \.0) { cat, done, total in
                            VStack(spacing: 6) {
                                HStack {
                                    Label(cat.displayName, systemImage: iconForCategory(cat))
                                        .font(.subheadline)
                                        .foregroundStyle(colorForCategory(cat))
                                    Spacer()
                                    Text("\(done)/\(total)")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.secondary)
                                }
                                ProgressBar(fraction: total > 0 ? Double(done) / Double(total) : 0,
                                            color: colorForCategory(cat))
                            }
                        }
                    }
                    .detailCard()
                }

                // Completion by day of week
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "Completion by Day of Week")
                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(byWeekday, id: \.0) { day, dayRate in
                            VStack(spacing: 4) {
                                Text("\(Int(dayRate * 100))%")
                                    .font(.system(size: 8, weight: .medium))
                                    .foregroundStyle(.secondary)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(dayRate >= 0.8 ? Color("MifugoGreen")
                                         : dayRate >= 0.5 ? Color("MifugoOrange")
                                         : Color("MifugoRed"))

                                    .frame(height: max(4, CGFloat(dayRate) * 80))
                                Text(day)
                                    .font(.system(size: 9))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 110)
                }
                .detailCard()

                // Missed tasks list
                if !missed.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        DetailSectionHeader(title: "Missed Tasks (\(missed.count))")
                        ForEach(missed.sorted { $0.scheduledTime > $1.scheduledTime }.prefix(10)) { task in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(vm.taskType(for: task)?.name ?? "Task")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(vm.animals.first { $0.id == task.animalId }?.name ?? "—")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(task.scheduledTime, style: .date)
                                    .font(.caption).foregroundStyle(Color("MifugoRed"))
                            }
                            .padding(.vertical, 2)
                            if task.id != missed.sorted(by: { $0.scheduledTime > $1.scheduledTime }).prefix(10).last?.id {
                                Divider()
                            }
                        }
                        if missed.count > 10 {
                            Text("+ \(missed.count - 10) more")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .detailCard()
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Tasks")
        .navigationBarTitleDisplayMode(.large)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - DRILL-DOWN: Animals
// ─────────────────────────────────────────────────────────────────────────────

struct AnimalDetailView: View {
    @EnvironmentObject var vm: AppViewModel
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
            VStack(spacing: 20) {

                // Herd status grid
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "Herd Status")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(AnimalStatus.allCases) { status in
                            let count = vm.animals.filter { $0.status == status }.count
                            if count > 0 {
                                HStack {
                                    Circle().fill(colorForStatus(status)).frame(width: 8, height: 8)
                                    Text(status.displayName).font(.system(size: 12))
                                    Spacer()
                                    Text("\(count)").font(.system(size: 14, weight: .bold))
                                }
                                .padding(10)
                                .background(Color(.systemGroupedBackground))
                                .cornerRadius(10)
                            }
                        }
                    }
                }
                .detailCard()

                // By stage
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "By Stage")
                    ForEach(AnimalStage.allCases) { stage in
                        let animals = vm.animals.filter { $0.stage == stage }
                        if !animals.isEmpty {
                            HStack {
                                Text(stage.emoji)
                                Text(stage.displayName).font(.subheadline)
                                Spacer()
                                Text("\(animals.count)")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color("MifugoGreen"))
                            }
                        }
                    }
                }
                .detailCard()

                // Per-animal activity
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "Activity This Month")
                    ForEach(vm.animals) { animal in
                        let (done, total) = taskCounts(for: animal.id)
                        let milk = milkTotal(for: animal.id)
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(animal.stage.emoji)
                                    Text(animal.name).font(.system(size: 14, weight: .semibold))
                                }
                                Text(animal.breed).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if milk > 0 {
                                Label(String(format: "%.1fL", milk), systemImage: "drop.fill")
                                    .font(.caption).foregroundStyle(.cyan)
                            }
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(done)/\(total)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(total == 0 ? .secondary : done == total ? Color("MifugoGreen") : Color("MifugoOrange"))
                                Text("tasks").font(.system(size: 9)).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        if animal.id != vm.animals.last?.id { Divider() }
                    }
                }
                .detailCard()
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Animals")
        .navigationBarTitleDisplayMode(.large)
    }

    private func colorForStatus(_ status: AnimalStatus) -> Color {
        switch status {
        case .healthy:              return Color("MifugoGreen")
        case .illWithTreatment:     return Color("MifugoOrange")
        case .illWithoutTreatment:  return Color("MifugoRed")
        case .culled, .sold:        return .secondary
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - DRILL-DOWN: Milk
// ─────────────────────────────────────────────────────────────────────────────

struct MilkDetailView: View {
    @EnvironmentObject var vm: AppViewModel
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
            VStack(spacing: 20) {

                // Headline stats
                HStack(spacing: 0) {
                    MiniStat(value: String(format: "%.1fL", total), label: "Total", color: .cyan)
                    Divider().frame(height: 36).padding(.horizontal, 12)
                    MiniStat(value: String(format: "%.1fL", daysRecorded > 0 ? total / Double(daysRecorded) : 0),
                             label: "Avg/Day", color: .primary)
                    Divider().frame(height: 36).padding(.horizontal, 12)
                    MiniStat(value: "\(daysRecorded)", label: "Days", color: .primary)
                    if let peak = peakDay {
                        Divider().frame(height: 36).padding(.horizontal, 12)
                        MiniStat(value: String(format: "%.1fL", peak.volume), label: "Peak Day \(peak.day)", color: .cyan)
                    }
                }
                .detailCard()

                // Morning vs Evening
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "Morning vs Evening")
                    HStack(spacing: 12) {
                        SessionPill(label: "🌅 Morning", value: morningTotal, total: total, color: Color("MifugoOrange"))
                        SessionPill(label: "🌙 Evening", value: eveningTotal, total: total, color: .indigo)
                    }
                }
                .detailCard()

                // Daily bar chart
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "Daily Production")
                    if #available(iOS 17.0, *) {
                        Chart(daily) { point in
                            BarMark(x: .value("Day", "\(point.day)"), y: .value("Litres", point.volume))
                                .foregroundStyle(point.volume > 0 ? Color.cyan.gradient : Color(.systemGroupedBackground).gradient)
                                .cornerRadius(3)
                        }
                        .chartYAxis { AxisMarks(position: .leading) }
                        .chartXAxis { AxisMarks(values: .stride(by: 5)) { AxisValueLabel() } }
                        .frame(height: 160)
                    } else {
                        MiniSparkline(data: daily.map(\.volume), color: .cyan).frame(height: 100)
                    }
                }
                .detailCard()

                // Per-animal
                if !byAnimal.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        DetailSectionHeader(title: "By Animal")
                        ForEach(byAnimal, id: \.0.id) { animal, vol in
                            let frac = total > 0 ? vol / total : 0
                            VStack(spacing: 6) {
                                HStack {
                                    Text(animal.stage.emoji)
                                    Text(animal.name).font(.subheadline)
                                    Spacer()
                                    Text(String(format: "%.1fL  (%d%%)", vol, Int(frac * 100)))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.secondary)
                                }
                                ProgressBar(fraction: frac, color: .cyan)
                            }
                        }
                    }
                    .detailCard()
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Milk Production")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct SessionPill: View {
    let label: String
    let value: Double
    let total: Double
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(String(format: "%.1fL", value))
                .font(.system(size: 18, weight: .bold)).foregroundStyle(color)
            Text(total > 0 ? "\(Int(value / total * 100))%" : "—")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.08))
        .cornerRadius(12)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - DRILL-DOWN: Supplies
// ─────────────────────────────────────────────────────────────────────────────

struct SupplyDetailView: View {
    @EnvironmentObject var vm: AppViewModel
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
            VStack(spacing: 20) {

                // Spend vs Restock headline
                HStack(spacing: 0) {
                    MiniStat(value: "KSh \(Int(stats.totalSupplyCost))", label: "Consumed",  color: Color("MifugoOrange"))
                    Divider().frame(height: 36).padding(.horizontal, 12)
                    MiniStat(value: "KSh \(Int(restockTotal))",          label: "Restocked", color: Color("MifugoGreen"))
                    Divider().frame(height: 36).padding(.horizontal, 12)
                    MiniStat(value: "\(vm.lowStockSupplies.count)",      label: "Low Stock", color: vm.lowStockSupplies.isEmpty ? Color("MifugoGreen") : Color("MifugoRed"))
                }
                .detailCard()

                // Spend by supply
                if !stats.topSupplies.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        DetailSectionHeader(title: "Spend by Supply")
                        ForEach(stats.topSupplies) { s in
                            let frac = stats.totalSupplyCost > 0 ? s.totalCost / stats.totalSupplyCost : 0
                            VStack(spacing: 6) {
                                HStack {
                                    Text(s.category.emoji)
                                    Text(s.supplyName).font(.subheadline)
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 1) {
                                        Text("KSh \(Int(s.totalCost))")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text("\(String(format: "%.1f", s.totalQty)) units · \(s.taskCount) tasks")
                                            .font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                ProgressBar(fraction: frac, color: Color("MifugoOrange"))
                            }
                        }
                    }
                    .detailCard()
                }

                // Current inventory
                VStack(alignment: .leading, spacing: 12) {
                    DetailSectionHeader(title: "Current Inventory")
                    ForEach(vm.supplies.sorted { ($0.isLowStock ? 0 : 1) < ($1.isLowStock ? 0 : 1) }) { supply in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(supply.category.emoji)
                                    Text(supply.name).font(.system(size: 14, weight: .semibold))
                                    if supply.isLowStock {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .font(.caption2).foregroundStyle(Color("MifugoRed"))
                                    }
                                }
                                Text("Reorder at \(String(format: "%.0f", supply.reorderLevel)) \(supply.unitOfMeasure.displayName)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(supply.isLowStock ? Color("MifugoRed"): Color("MifugoGreen"))
                                Text("KSh \(String(format: "%.2f", supply.unitCost))/\(supply.unitOfMeasure.displayName)")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 3)
                        if supply.id != vm.supplies.last?.id { Divider() }
                    }
                }
                .detailCard()

                // Restock log
                if !monthRestocks.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        DetailSectionHeader(title: "Restocks This Month (\(monthRestocks.count))")
                        ForEach(monthRestocks.sorted { $0.date > $1.date }) { r in
                            let supplyName = vm.supplies.first { $0.id == r.supplyId }?.name ?? "Unknown"
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(supplyName).font(.system(size: 14, weight: .semibold))
                                    Text(r.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("KSh \(String(format: "%.2f", r.totalCost))")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Color("MifugoGreen"))
                                    Text("+\(String(format: "%.1f", r.quantityAdded)) @ KSh \(String(format: "%.2f", r.unitCostAtRestock))")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 3)
                            if r.id != monthRestocks.sorted(by: { $0.date > $1.date }).last?.id { Divider() }
                        }
                    }
                    .detailCard()
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Supplies")
        .navigationBarTitleDisplayMode(.large)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Shared Detail Components
// ─────────────────────────────────────────────────────────────────────────────

private struct DetailSectionHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .tracking(0.5)
    }
}

private struct ProgressBar: View {
    let fraction: Double
    let color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4).fill(Color(.systemGroupedBackground)).frame(height: 6)
                RoundedRectangle(cornerRadius: 4).fill(color)
                    .frame(width: geo.size.width * CGFloat(max(0, min(1, fraction))), height: 6)
            }
        }
        .frame(height: 6)
    }
}

private struct LabeledCounter: View {
    let value: Int
    let label: String
    let color: Color
    var body: some View {
        HStack(spacing: 8) {
            Text("\(value)")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .frame(minWidth: 32, alignment: .leading)
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
    }
}

private struct CompletionRing: View {
    let rate: Double
    var body: some View {
        ZStack {
            Circle().stroke(Color(.systemGroupedBackground), lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(rate))
                .stroke(
                    rate >= 0.8 ? Color("MifugoGreen") : Color("MifugoOrange"),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.7), value: rate)
            VStack(spacing: 0) {
                Text("\(Int(rate * 100))%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text("done")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private extension View {
    func detailCard() -> some View {
        self.padding()
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Category Helpers
// ─────────────────────────────────────────────────────────────────────────────

private func iconForCategory(_ category: TaskCategory) -> String {
    switch category {
    case .feeding:     return "fork.knife"
    case .milking:     return "drop"
    case .breeding:    return "heart"
    case .weighing:    return "scalemass"
    case .treatment:   return "cross.case"
    case .vaccination: return "syringe"
    }
}

private func colorForCategory(_ category: TaskCategory) -> Color {
    switch category {
    case .feeding:     return Color("MifugoGreen")
    case .milking:     return .blue
    case .breeding:    return .pink
    case .weighing:    return Color("MifugoOrange")
    case .treatment:   return Color("MifugoRed")
    case .vaccination: return .purple
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Preview
// ─────────────────────────────────────────────────────────────────────────────

#Preview {
    MonthlyOverviewView().environmentObject(AppViewModel())
}

// MifugoCare — MonthlyOverviewView.swift
// Monthly stats, milk bar chart, supply cost breakdown
// Klaxon Digital · March 2026

import SwiftUI
import Charts

struct MonthlyOverviewView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var displayMonth: Date = Date()

    private var stats: MonthlyStats { vm.monthlyStats(for: displayMonth) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    MonthPicker(date: $displayMonth)
                        .padding(.horizontal)

                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible())],
                        spacing: 14
                    ) {
                        StatCard(
                            title: "Total Tasks",
                            value: "\(stats.totalTasks)",
                            icon: "checkmark.circle.fill",
                            color: Color("MifugoGreen")
                        )
                        StatCard(
                            title: "Completed",
                            value: "\(stats.completedTasks)",
                            icon: "checkmark.seal.fill",
                            color: .blue
                        )
                        StatCard(
                            title: "Milk (L)",
                            value: String(format: "%.1f", stats.totalMilkLitres),
                            icon: "drop.fill",
                            color: .cyan
                        )
                        StatCard(
                            title: "Supply Cost",
                            value: "KSh \(Int(stats.totalSupplyCost))",
                            icon: "cart.fill",
                            color: MifugoTheme.amber
                        )
                    }
                    .padding(.horizontal)

                    CompletionProgressCard(stats: stats)
                        .padding(.horizontal)

                    MilkBarChart(data: stats.dailyMilk)
                        .padding(.horizontal)

                    if !stats.topSupplies.isEmpty {
                        TopSuppliesCard(
                            supplies: stats.topSupplies,
                            totalCost: stats.totalSupplyCost
                        )
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Monthly Overview")
            .navigationBarTitleDisplayMode(.large)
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
                    .foregroundStyle((Color("MifugoGreen")))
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
                    .foregroundStyle((Color("MifugoGreen")))
            }
            .opacity(isCurrentMonth ? 0.3 : 1.0)
            .disabled(isCurrentMonth)
        }
    }

    private var isCurrentMonth: Bool {
        let cal = Calendar.current
        return cal.isDate(date, equalTo: Date(), toGranularity: .month)
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Completion Progress

struct CompletionProgressCard: View {
    let stats: MonthlyStats

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Task Completion")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Text("\(Int(stats.completionRate * 100))%")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(stats.completionRate >= 0.8 ? (Color("MifugoGreen")) : MifugoTheme.amber)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.systemGroupedBackground))
                        .frame(height: 12)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(stats.completionRate >= 0.8 ? (Color("MifugoGreen")) : MifugoTheme.amber)
                        .frame(width: geo.size.width * stats.completionRate, height: 12)
                        .animation(.easeInOut(duration: 0.6), value: stats.completionRate)
                }
            }
            .frame(height: 12)

            HStack {
                Label("\(stats.completedTasks) completed", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle((Color("MifugoGreen")))
                Spacer()
                if stats.missedTasks > 0 {
                    Label("\(stats.missedTasks) missed", systemImage: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(MifugoTheme.red)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Milk Bar Chart

struct MilkBarChart: View {
    let data: [DailyMilk]

    private var maxVol: Double { data.map(\.volume).max() ?? 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Daily Milk Production (L)")
                .font(.system(size: 16, weight: .semibold))

            if #available(iOS 17.0, *) {
                Chart(data) { point in
                    BarMark(
                        x: .value("Day", "\(point.day)"),
                        y: .value("Litres", point.volume)
                    )
                    .foregroundStyle(point.volume > 0 ? (Color("MifugoGreen")) : Color(.systemGroupedBackground))
                    .cornerRadius(3)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: 5)) { value in
                        AxisValueLabel()
                    }
                }
                .frame(height: 180)
            } else {
                // Fallback for < iOS 17 (should not occur given min target)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(data) { point in
                            VStack(spacing: 2) {
                                Rectangle()
                                    .fill(point.volume > 0 ? (Color("MifugoGreen")) : Color(.systemGroupedBackground))
                                    .frame(width: 10, height: max(4, CGFloat(point.volume / maxVol) * 140))
                                Text("\(point.day)")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(height: 180)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Top Supplies

struct TopSuppliesCard: View {
    let supplies: [SupplyUsageSummary]
    let totalCost: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Top Supplies Used")
                .font(.system(size: 16, weight: .semibold))

            ForEach(supplies) { s in
                let fraction = totalCost > 0 ? s.totalCost / totalCost : 0
                VStack(spacing: 6) {
                    HStack {
                        Text(s.category.emoji)
                        Text(s.supplyName)
                            .font(.subheadline)
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("KSh \(Int(s.totalCost))")
                                .font(.system(size: 13, weight: .semibold))
                            Text("\(String(format: "%.0f", s.totalQty)) units · \(s.taskCount) tasks")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(.systemGroupedBackground))
                                .frame(height: 6)
                            RoundedRectangle(cornerRadius: 4)
                                .fill((Color("MifugoGreen")))
                                .frame(width: geo.size.width * fraction, height: 6)
                        }
                    }
                    .frame(height: 6)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

#Preview {
    MonthlyOverviewView().environmentObject(AppViewModel())
}

//
// MifugoCare — SuppliesView.swift
// Supply inventory, restock sheet, shopping cart link
// Klaxon Digital · March 2026
//

import SwiftUI

// MARK: - Supplies View (Accessibility Enabled)

struct SuppliesView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @State private var showAddSupply = false
    @State private var selectedSupply: Supply?
    @State private var searchText = ""
    @State private var filterCategory: SupplyCategory? = nil

    private var filtered: [Supply] {
        vm.supplies.filter { s in
            let nameMatch = searchText.isEmpty || s.name.localizedCaseInsensitiveContains(searchText)
            let catMatch  = filterCategory == nil || s.category == filterCategory
            return nameMatch && catMatch
        }
        .sorted { ($0.isLowStock ? 0 : 1) < ($1.isLowStock ? 0 : 1) }
    }

    var body: some View {
        NavigationStack {
            List {
                // Low stock banner
                if !vm.lowStockSupplies.isEmpty {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "cart.badge.minus")
                                .font(.system(size: 22 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                            VStack(alignment: .leading) {
                                Text("\(vm.lowStockSupplies.count) supplies running low")
                                    .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .semibold))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                                Text("Tap to reorder from mifugodigital.co.ke")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                            Spacer()
                            Link(destination: URL(string: "https://shop.mifugodigital.co.ke")!) {
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .font(.system(size: 22 * accessibility.fontSizeMultiplier))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                            }
                            .accessibilityLabel("Reorder supplies")
                            .accessibilityHint("Opens Mifugo Digital shop website")
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
                }

                ForEach(SupplyCategory.allCases) { category in
                    let items = filtered.filter { $0.category == category }
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { supply in
                                SupplyCard(supply: supply, accessibility: accessibility)
                                    .contentShape(Rectangle())
                                    .onTapGesture { selectedSupply = supply }
                                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            }
                        } header: {
                            Text("\(category.emoji) \(category.displayName)")
                                .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search supplies")
            .background(accessibility.highContrastMode ? Theme.darkGreen : Color.clear)
            .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
            .navigationTitle("Supplies")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Link(destination: URL(string: "https://shop.mifugodigital.co.ke")!) {
                            Image(systemName: "cart")
                                .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                        }
                        .accessibilityLabel("Shop")
                        .accessibilityHint("Opens Mifugo Digital shop")
                        
                        Button { showAddSupply = true } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                        }
                        .accessibilityLabel("Add Supply")
                        .accessibilityHint("Opens form to add a new supply item")
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button("All Categories") { filterCategory = nil }
                        ForEach(SupplyCategory.allCases) { c in
                            Button("\(c.emoji) \(c.displayName)") { filterCategory = c }
                        }
                    } label: {
                        Image(systemName: filterCategory != nil
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                        .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                        .foregroundStyle((filterCategory != nil) ? (accessibility.highContrastMode ? .white : Theme.green) : (accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText))
                    }
                    .accessibilityLabel("Filter supplies")
                    .accessibilityHint("Filter supplies by category")
                }
            }
            .sheet(isPresented: $showAddSupply) {
                SupplyFormView(supply: nil)
            }
            .sheet(item: $selectedSupply) { supply in
                SupplyDetailSheet(supply: supply)
            }
        }
    }
}

// MARK: - Supply Card (Accessibility Enabled)

struct SupplyCard: View {
    let supply: Supply
    let accessibility: AccessibilityManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(supply.name)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        if supply.isLowStock {
                            Label("Low", systemImage: "exclamationmark.triangle.fill")
                                .font(.system(size: 10 * accessibility.fontSizeMultiplier, weight: .semibold))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                                .labelStyle(.titleAndIcon)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Theme.red.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                        }
                    }
                    Text("KES \(String(format: "%.2f", supply.unitCost)) / \(supply.unitOfMeasure.displayName)")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .medium))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.tertiaryText)
            }

            HStack(spacing: 20) {
                StockIndicator(
                    label: "Stock",
                    value: "\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName)",
                    color: supply.isLowStock ? Theme.red : Theme.green,
                    accessibility: accessibility
                )
                StockIndicator(
                    label: "Reorder at",
                    value: "\(String(format: "%.0f", supply.reorderLevel)) \(supply.unitOfMeasure.displayName)",
                    color: .secondary,
                    accessibility: accessibility
                )
            }

            GeometryReader { geo in
                let fraction = supply.reorderLevel > 0
                    ? min(1.0, supply.currentStock / (supply.reorderLevel * 3))
                    : 0.5
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: Theme.Radius.xs, style: .continuous)
                        .fill(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: Theme.Radius.xs, style: .continuous)
                        .fill(supply.isLowStock ? Theme.red : Theme.green)
                        .frame(width: geo.size.width * fraction, height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(supply.name), \(supply.isLowStock ? "Low stock" : "In stock")")
        .accessibilityValue("\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName) available, reorder at \(String(format: "%.0f", supply.reorderLevel))")
    }
}

struct StockIndicator: View {
    let label: String
    let value: String
    let color: Color
    let accessibility: AccessibilityManager

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10 * accessibility.fontSizeMultiplier))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            Text(value)
                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(accessibility.highContrastMode ? .white : color)
        }
    }
}

// MARK: - Supply Detail Sheet (Accessibility Enabled)

struct SupplyDetailSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss

    let supply: Supply

    @State private var showRestock     = false
    @State private var showEdit        = false
    @State private var showDeleteAlert = false

    private var live: Supply { vm.supply(id: supply.id) ?? supply }
    private var restockHistory: [SupplyRestock] {
        vm.supplyRestocks
            .filter { $0.supplyId == supply.id }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    // Header
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(live.name)
                                    .font(.system(size: 22 * accessibility.fontSizeMultiplier, weight: .semibold))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                Text("\(live.category.emoji) \(live.category.displayName)")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                            Spacer()
                            if live.isLowStock {
                                Label("Low stock", systemImage: "exclamationmark.triangle.fill")
                                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .semibold))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Theme.red.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))

                    // Stats row
                    HStack(spacing: 10) {
                        DetailStatCard(
                            label: "In stock",
                            value: "\(String(format: "%.1f", live.currentStock))",
                            unit: live.unitOfMeasure.displayName,
                            valueColor: live.isLowStock ? Theme.red : Theme.green,
                            accessibility: accessibility
                        )
                        DetailStatCard(
                            label: "Reorder at",
                            value: "\(String(format: "%.0f", live.reorderLevel))",
                            unit: live.unitOfMeasure.displayName,
                            valueColor: .primary,
                            accessibility: accessibility
                        )
                        DetailStatCard(
                            label: "Unit cost",
                            value: "KES \(String(format: "%.0f", live.unitCost))",
                            unit: "/ \(live.unitOfMeasure.displayName)",
                            valueColor: .primary,
                            accessibility: accessibility
                        )
                    }

                    // Stock level bar
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Stock level")
                                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                            Spacer()
                            Text("\(String(format: "%.1f", live.currentStock)) / \(String(format: "%.0f", live.reorderLevel * 3)) \(live.unitOfMeasure.displayName)")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                        }
                        GeometryReader { geo in
                            let fraction = live.reorderLevel > 0
                                ? min(1.0, live.currentStock / (live.reorderLevel * 3))
                                : 0.5
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                                    .fill(accessibility.highContrastMode ? Theme.darkGreen : Theme.separator)
                                    .frame(height: 10)
                                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                                    .fill(live.isLowStock ? Theme.red : Theme.green)
                                    .frame(width: max(10, geo.size.width * fraction), height: 10)
                                    .animation(accessibility.reduceMotion ? nil : .easeInOut, value: fraction)
                            }
                        }
                        .frame(height: 10)

                        GeometryReader { geo in
                            let tickX = geo.size.width / 3
                            VStack(spacing: 1) {
                                Rectangle()
                                    .fill(accessibility.highContrastMode ? Color.white : Theme.separator)
                                    .frame(width: 1, height: 8)
                                Text("Reorder")
                                    .font(.system(size: 9 * accessibility.fontSizeMultiplier))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                            .offset(x: tickX - 0.5)
                        }
                        .frame(height: 20)
                    }
                    .padding(14)
                    .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))

                    // Restock button
                    Button { showRestock = true } label: {
                        HStack {
                            Spacer()
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                            Text("Restock supply")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                            Spacer()
                        }
                        .foregroundStyle(.white)
                        .padding(.vertical, 15)
                        .background(Theme.green)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    }
                    .accessibilityLabel("Restock supply")
                    .accessibilityHint("Add more quantity to this supply")

                    // Reorder link
                    if live.isLowStock {
                        Link(destination: URL(string: "https://shop.mifugodigital.co.ke")!) {
                            HStack {
                                Spacer()
                                Image(systemName: "cart.fill")
                                    .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                                Text("Order from mifugodigital.co.ke")
                                    .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .medium))
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                Spacer()
                            }
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.red)
                            .padding(.vertical, 13)
                            .background(Theme.red.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                        }
                        .accessibilityLabel("Order from Mifugo Digital shop")
                    }

                    // Edit/Delete buttons
                    HStack(spacing: 10) {
                        Button { showEdit = true } label: {
                            HStack {
                                Spacer()
                                Image(systemName: "pencil")
                                    .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                                Text("Edit details")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium))
                                Spacer()
                            }
                            .foregroundStyle(accessibility.highContrastMode ? .white : .blue)
                            .padding(.vertical, 13)
                            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                        }
                        .accessibilityLabel("Edit supply details")

                        Button(role: .destructive) { showDeleteAlert = true } label: {
                            HStack {
                                Spacer()
                                Image(systemName: "trash")
                                    .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                                Text("Delete")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium))
                                Spacer()
                            }
                            .foregroundStyle(Theme.red)
                            .padding(.vertical, 13)
                            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                        }
                        .accessibilityLabel("Delete supply")
                    }

                    // Restock history
                    if !restockHistory.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            RestockCostChart(restocks: restockHistory, unit: live.unitOfMeasure.displayName, accessibility: accessibility)
                                .frame(height: 180)
                                .padding(14)

                            Divider()

                            ForEach(restockHistory.prefix(5)) { r in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(r.date, style: .date)
                                            .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .semibold))
                                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                        Text("\(String(format: "%.1f", r.quantityAdded)) \(live.unitOfMeasure.displayName) added")
                                            .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("KES \(String(format: "%.2f", r.totalCost))")
                                            .font(.system(size: 14 * accessibility.fontSizeMultiplier, weight: .semibold))
                                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                        Text("@ KES \(String(format: "%.2f", r.unitCostAtRestock))/\(live.unitOfMeasure.displayName)")
                                            .font(.system(size: 11 * accessibility.fontSizeMultiplier))
                                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)

                                if r.id != restockHistory.prefix(5).last?.id {
                                    Divider().padding(.leading, 14)
                                }
                            }
                        }
                        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                    }

                    Spacer(minLength: 20)
                }
                .padding(16)
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
            .navigationTitle(live.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                }
            }
            .sheet(isPresented: $showRestock) {
                RestockSheet(supply: live)
            }
            .sheet(isPresented: $showEdit) {
                SupplyFormView(supply: live)
            }
            .alert("Delete \(live.name)?", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) {
                    vm.deleteSupply(id: live.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will permanently remove the supply and all its restock history. This cannot be undone.")
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier))
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Detail Stat Card (Accessibility Enabled)

struct DetailStatCard: View {
    let label: String
    let value: String
    let unit: String
    let valueColor: Color
    let accessibility: AccessibilityManager

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            Text(value)
                .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(accessibility.highContrastMode ? .white : valueColor)
            Text(unit)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier))
                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.separator.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
}

// MARK: - Restock Sheet (Accessibility Enabled)

struct RestockSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss
    let supply: Supply

    @State private var qty: String = ""
    @State private var costOverride: String
    @State private var costEdited = false

    init(supply: Supply) {
        self.supply = supply
        _costOverride = State(initialValue: String(format: "%.2f", supply.unitCost))
    }

    private var parsedCost: Double? { Double(costOverride).flatMap { $0 > 0 ? $0 : nil } }
    private var effectiveUnitCost: Double { parsedCost ?? 0 }
    private var parsedQty: Double? { Double(qty).flatMap { $0 > 0 ? $0 : nil } }
    private var totalCost: Double { (parsedQty ?? 0) * effectiveUnitCost }
    private var canConfirm: Bool { parsedCost != nil && parsedQty != nil }

    private var restockHistory: [SupplyRestock] {
        vm.supplyRestocks
            .filter { $0.supplyId == supply.id }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Supply") {
                        Text(supply.name)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                    LabeledContent("Current Stock") {
                        Text("\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName)")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                    LabeledContent("Recorded Unit Cost") {
                        Text("KES \(String(format: "%.2f", supply.unitCost))")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                }

                Section {
                    HStack {
                        TextField("0.00", text: $costOverride)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(costEdited
                                             ? (accessibility.highContrastMode ? .white : Theme.primaryText)
                                             : (accessibility.highContrastMode ? .white.opacity(0.6) : Theme.secondaryText))
                            .onChange(of: costOverride) { _, _ in costEdited = true }
                        Text("KES per \(supply.unitOfMeasure.displayName)")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                    if parsedQty != nil {
                        LabeledContent("Total Restock Cost") {
                            Text("KES \(String(format: "%.2f", totalCost))")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                                .foregroundStyle(totalCost > 0 ? (accessibility.highContrastMode ? .white : Theme.primaryText) : Theme.secondaryText)
                        }
                    }
                } header: {
                    Text("Cost at Restock")
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                } footer: {
                    Text("Required. The previous stock cost is shown in light gray — edit it if the price has changed.")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                }

                Section("Quantity to Add") {
                    HStack {
                        TextField("0", text: $qty)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        Text(supply.unitOfMeasure.displayName)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                    if let q = parsedQty {
                        LabeledContent("New Stock Total") {
                            Text("\(String(format: "%.1f", supply.currentStock + q)) \(supply.unitOfMeasure.displayName)")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                        }
                    }
                }

                if !restockHistory.isEmpty {
                    Section {
                        RestockCostChart(restocks: restockHistory, unit: supply.unitOfMeasure.displayName, accessibility: accessibility)
                            .frame(height: 180)
                            .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                    } header: {
                        HStack {
                            Text("Price history")
                                .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                            Spacer()
                            Text("\(restockHistory.count) restocks")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                        }
                    }
                }
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Color.clear)
            .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
            .safeAreaInset(edge: .bottom) {
                MainActionBar {
                    MainActionButton(
                        title: "Confirm Restock",
                        isEnabled: canConfirm,
                        action: confirmRestock
                    )
                }
            }
            .navigationTitle("Restock \(supply.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.secondaryText)
                }
            }
        }
        // Open tall enough to show quantity and cost fields without scrolling
        // half a screen; the user can still drag to full height.
        .presentationDetents([.fraction(0.82), .large])
        .presentationDragIndicator(.visible)
    }

    private func confirmRestock() {
        guard let q = parsedQty, let cost = parsedCost else { return }
        vm.restockSupply(id: supply.id, quantity: q, unitCostAtRestock: cost)
        dismiss()
    }
}

// MARK: - Restock Cost Chart (Accessibility Enabled)

struct RestockCostChart: View {
    let restocks: [SupplyRestock]
    let unit: String
    let accessibility: AccessibilityManager

    private var chronological: [SupplyRestock] { restocks.reversed() }
    private var maxCost: Double { (chronological.map(\.unitCostAtRestock).max() ?? 1) * 1.25 }
    private var minCost: Double { max(0, (chronological.map(\.unitCostAtRestock).min() ?? 0) * 0.8) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("KES / \(unit)")
                    .font(.system(size: 10 * accessibility.fontSizeMultiplier))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                Spacer()
                if chronological.count >= 2 {
                    let first = chronological.first!.unitCostAtRestock
                    let last  = chronological.last!.unitCostAtRestock
                    let pct   = ((last - first) / first) * 100
                    let up    = last >= first
                    Label(String(format: "%+.1f%%", pct),
                          systemImage: up ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(up ? Theme.red : Theme.green)
                }
            }

            GeometryReader { geo in
                let barCount     = chronological.count
                let spacing      = CGFloat(6)
                let totalSpacing = spacing * CGFloat(barCount - 1)
                let barWidth     = max(8, (geo.size.width - totalSpacing) / CGFloat(barCount))
                let chartH       = geo.size.height - 28

                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(Array(chronological.enumerated()), id: \.element.id) { idx, r in
                        let fraction = maxCost > minCost
                            ? CGFloat((r.unitCostAtRestock - minCost) / (maxCost - minCost))
                            : 0.5
                        let barH     = max(4, fraction * chartH)
                        let isLatest = idx == barCount - 1

                        VStack(spacing: 0) {
                            if barWidth > 24 {
                                Text(String(format: "%.0f", r.unitCostAtRestock))
                                    .font(.system(size: 8 * accessibility.fontSizeMultiplier, weight: .medium))
                                    .foregroundStyle(isLatest ? Theme.green : (accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText))
                                    .frame(width: barWidth).lineLimit(1).minimumScaleFactor(0.6)
                            }
                            Spacer(minLength: 0)
                            RoundedRectangle(cornerRadius: Theme.Radius.xs, style: .continuous)
                                .fill(isLatest ? Theme.green : Theme.green.opacity(0.45))
                                .frame(width: barWidth, height: barH)
                            Text(shortDate(r.date))
                                .font(.system(size: 8 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                .frame(width: barWidth).lineLimit(1).minimumScaleFactor(0.5)
                                .padding(.top, 3)
                        }
                        .frame(height: chartH + 28)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Price history chart")
        .accessibilityValue("Shows unit cost changes over time")
    }

    private func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = chronological.count > 6 ? "d/M" : "d MMM"
        return f.string(from: date)
    }
}

// MARK: - Supply Form (Accessibility Enabled)

struct SupplyFormView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss

    let supply: Supply?

    @State private var name: String
    @State private var category: SupplyCategory
    @State private var unit: SupplyUnit
    @State private var unitCost: String
    @State private var currentStock: String
    @State private var reorderLevel: String

    init(supply: Supply?) {
        self.supply = supply
        _name         = State(initialValue: supply?.name ?? "")
        _category     = State(initialValue: supply?.category ?? .feed)
        _unit         = State(initialValue: supply?.unitOfMeasure ?? .kg)
        _unitCost     = State(initialValue: supply.map { "\($0.unitCost)" } ?? "")
        _currentStock = State(initialValue: supply.map { "\($0.currentStock)" } ?? "")
        _reorderLevel = State(initialValue: supply.map { "\($0.reorderLevel)" } ?? "")
    }

    private var isValid: Bool {
        !name.isEmpty && Double(unitCost) != nil && Double(currentStock) != nil && Double(reorderLevel) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Supply Info") {
                    TextField("Name (e.g. Maize Hay)", text: $name)
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    Picker("Category", selection: $category) {
                        ForEach(SupplyCategory.allCases) { c in
                            Text("\(c.emoji) \(c.displayName)")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                                .tag(c)
                        }
                    }
                    Picker("Unit", selection: $unit) {
                        ForEach(SupplyUnit.allCases, id: \.self) { u in
                            Text(u.displayName)
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                                .tag(u)
                        }
                    }
                }

                Section("Stock & Pricing") {
                    HStack {
                        Text("Unit Cost (KES)")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        Spacer()
                        TextField("0", text: $unitCost)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    }
                    HStack {
                        Text("Current Stock")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        Spacer()
                        TextField("0", text: $currentStock)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    }
                    HStack {
                        Text("Reorder Level")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        Spacer()
                        TextField("0", text: $reorderLevel)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    }
                }

            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Color.clear)
            .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
            .safeAreaInset(edge: .bottom) {
                MainActionBar {
                    MainActionButton(
                        title: supply == nil ? "Add Supply" : "Save Changes",
                        isEnabled: isValid,
                        action: { save(); dismiss() }
                    )
                }
            }
            .navigationTitle(supply == nil ? "Add Supply" : "Edit Supply")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.secondaryText)
                }
            }
        }
    }

    private func save() {
        let s = Supply(
            id: supply?.id ?? UUID().uuidString,
            name: name, category: category, unitOfMeasure: unit,
            unitCost: Double(unitCost) ?? 0,
            currentStock: Double(currentStock) ?? 0,
            reorderLevel: Double(reorderLevel) ?? 0
        )
        if supply != nil { vm.updateSupply(s) } else { vm.addSupply(s) }
    }
}

#Preview {
    SuppliesView().environmentObject(AppViewModel())
}


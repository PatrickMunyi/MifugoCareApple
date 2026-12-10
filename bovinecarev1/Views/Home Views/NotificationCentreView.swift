//
// MifugoCare — NotificationCentreView.swift
// Dedicated tab: live alert feed + notification preferences
// Klaxon Digital · April 2026
//

import SwiftUI

// MARK: - Notification Preferences Model

struct NotificationPreferences {
    var vaccinationDue:        Bool = true
    var illnessFlag:           Bool = true
    var weightCheckDue:        Bool = true
    var weaningStage:          Bool = false
    var overdueTasks:          Bool = true
    var trainerUpdates:        Bool = true
    var feedSchedule:          Bool = false
    var lowStock:              Bool = true
    var breedingAlert:         Bool = true
    var intervalTaskReminder:  Bool = true

    var vaccinationLeadDays:   Int = 2
    var intervalTaskLeadDays:  Int = 1
}

// MARK: - Alert Model

struct MifugoAlert: Identifiable, Equatable {
    let id       = UUID()
    let category: AlertCategory
    let title:    String
    let subtitle: String
    let date:     Date
    var isRead:   Bool = false
    
    func isDuplicate(of other: MifugoAlert) -> Bool {
        return self.title == other.title &&
               self.subtitle == other.subtitle &&
               self.category == other.category
    }

    enum AlertCategory: String, CaseIterable {
        case health = "HEALTH"
        case growth = "GROWTH"
        case task = "TASK"
        case trainer = "TRAINER"
        case supply = "SUPPLY"
        case breeding = "BREEDING"

        var displayName: String {
            switch self {
            case .health: return "Health"
            case .growth: return "Growth"
            case .task: return "Tasks"
            case .trainer: return "Trainer"
            case .supply: return "Supply"
            case .breeding: return "Breeding"
            }
        }
        
        var icon: String {
            switch self {
            case .health:   return "cross.case.fill"
            case .growth:   return "chart.line.uptrend.xyaxis"
            case .task:     return "checkmark.circle.fill"
            case .trainer:  return "person.fill.checkmark"
            case .supply:   return "cart.fill"
            case .breeding: return "heart.fill"
            }
        }

        var color: Color {
            switch self {
            case .health:   return Theme.red
            case .growth:   return Theme.green
            case .task:     return Theme.amber
            case .trainer:  return .purple
            case .supply:   return Theme.amber
            case .breeding: return .pink
            }
        }
    }
}

// MARK: - Filter State

struct NotificationFilters {
    var status: StatusFilter = .all
    var categories: Set<MifugoAlert.AlertCategory> = []
    var dateRange: DateRange = .all
    var searchText: String = ""
    
    enum StatusFilter: String, CaseIterable {
        case all = "All"
        case unread = "Unread"
        case read = "Read"
    }
    
    var hasActiveFilters: Bool {
        status != .all || !categories.isEmpty || dateRange != .all || !searchText.isEmpty
    }
    
    mutating func clearAll() {
        status = .all
        categories.removeAll()
        dateRange = .all
        searchText = ""
    }
}

enum DateRange: String, CaseIterable {
    case all = "All Time"
    case today = "Today"
    case week = "Last 7 Days"
    case month = "Last 30 Days"
    
    var calendarComponent: DateComponents? {
        switch self {
        case .all: return nil
        case .today: return DateComponents(day: 0)
        case .week: return DateComponents(day: -7)
        case .month: return DateComponents(day: -30)
        }
    }
}

// MARK: - Notification Centre View (Accessibility Enabled)

struct NotificationCentreView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @State private var showPreferences = false
    @State private var showFilterSheet = false
    @State private var filters = NotificationFilters()
    
    private var filteredAlerts: [MifugoAlert] {
        var filtered = vm.alerts
        
        switch filters.status {
        case .all: break
        case .unread: filtered = filtered.filter { !$0.isRead }
        case .read: filtered = filtered.filter { $0.isRead }
        }
        
        if !filters.categories.isEmpty {
            filtered = filtered.filter { filters.categories.contains($0.category) }
        }
        
        if let component = filters.dateRange.calendarComponent,
           let startDate = Calendar.current.date(byAdding: component, to: Date()) {
            filtered = filtered.filter { $0.date >= startDate }
        }
        
        if !filters.searchText.isEmpty {
            filtered = filtered.filter {
                $0.title.localizedCaseInsensitiveContains(filters.searchText) ||
                $0.subtitle.localizedCaseInsensitiveContains(filters.searchText)
            }
        }
        
        return filtered.sorted { $0.date > $1.date }
    }
    
    private var categoryCounts: [MifugoAlert.AlertCategory: Int] {
        var counts: [MifugoAlert.AlertCategory: Int] = [:]
        for alert in vm.alerts {
            counts[alert.category] = (counts[alert.category] ?? 0) + 1
        }
        return counts
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar with Filter Button
                HStack(spacing: Theme.Spacing.md) {
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                            .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
                        TextField("Search notifications...", text: $filters.searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        if !filters.searchText.isEmpty {
                            Button(action: { filters.searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                                    .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
                            }
                            .accessibilityLabel("Clear search")
                        }
                    }
                    .padding(Theme.Spacing.sm)
                    .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .stroke(Theme.separator.opacity(0.4), lineWidth: 0.5)
                    )
                    
                    // Filter Button with Badge
                    Button(action: { showFilterSheet = true }) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "line.3.horizontal.decrease.circle")
                                .font(.system(size: 22 * accessibility.fontSizeMultiplier))
                                .foregroundColor(filters.hasActiveFilters ? (accessibility.highContrastMode ? .white : Theme.green) : (accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText))
                            
                            if filters.hasActiveFilters {
                                Circle()
                                    .fill(Theme.red)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 2, y: -2)
                            }
                        }
                    }
                    .accessibilityLabel("Filter notifications")
                    .accessibilityHint(filters.hasActiveFilters ? "Active filters applied" : "Open filter options")
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, Theme.Spacing.sm)
                
                // Active Filters Summary
                if filters.hasActiveFilters {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.Spacing.sm) {
                            if filters.status != .all {
                                NotificationFilterChip(
                                    title: filters.status.rawValue,
                                    icon: filters.status == .unread ? "envelope.badge" : "envelope.open",
                                    color: .blue,
                                    accessibility: accessibility
                                ) {
                                    filters.status = .all
                                }
                            }
                            
                            ForEach(Array(filters.categories), id: \.self) { category in
                                NotificationFilterChip(
                                    title: category.displayName,
                                    icon: category.icon,
                                    color: category.color,
                                    accessibility: accessibility
                                ) {
                                    filters.categories.remove(category)
                                }
                            }
                            
                            if filters.dateRange != .all {
                                NotificationFilterChip(
                                    title: filters.dateRange.rawValue,
                                    icon: "calendar",
                                    color: .purple,
                                    accessibility: accessibility
                                ) {
                                    filters.dateRange = .all
                                }
                            }
                            
                            if !filters.searchText.isEmpty {
                                NotificationFilterChip(
                                    title: "Search: \(filters.searchText)",
                                    icon: "magnifyingglass",
                                    color: .gray,
                                    accessibility: accessibility
                                ) {
                                    filters.searchText = ""
                                }
                            }
                            
                            Button("Clear All") {
                                filters.clearAll()
                            }
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
                            .accessibilityLabel("Clear all filters")
                        }
                        .padding(.horizontal, Theme.Spacing.lg)
                        .padding(.vertical, Theme.Spacing.sm)
                    }
                    .background(accessibility.highContrastMode ? Theme.darkGreen.opacity(0.5) : Theme.groupedBackground.opacity(0.5))
                }
                
                Divider()
                
                // Alerts List
                if filteredAlerts.isEmpty {
                    EmptyAlertsView(hasActiveFilters: filters.hasActiveFilters, accessibility: accessibility) {
                        filters.clearAll()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredAlerts) { alert in
                            AlertRow(alert: alert, accessibility: accessibility) {
                                vm.markAlertRead(alert.id)
                            }
                            .listRowBackground(
                                alert.isRead
                                    ? (accessibility.highContrastMode ? Theme.darkGreen : Theme.cardBackground)
                                    : Theme.green.opacity(0.05)
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    if let index = vm.alerts.firstIndex(where: { $0.id == alert.id }) {
                                        vm.deleteAlerts(at: IndexSet([index]))
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                
                                if !alert.isRead {
                                    Button {
                                        vm.markAlertRead(alert.id)
                                    } label: {
                                        Label("Mark Read", systemImage: "envelope.open")
                                    }
                                    .tint(.blue)
                                }
                            }
                        }
                        .onDelete { vm.deleteAlerts(at: $0) }
                    }
                    .listStyle(.insetGrouped)
                    .animation(accessibility.reduceMotion ? nil : .default, value: filteredAlerts.count)
                    .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
                }
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showPreferences = true
                        } label: {
                            Label("Preferences", systemImage: "slider.horizontal.3")
                        }
                        
                        Divider()
                        
                        Button {
                            vm.markAllAlertsRead()
                        } label: {
                            Label("Mark All Read", systemImage: "envelope.open")
                        }
                        
                        Button {
                            vm.clearOldAlerts(daysOld: 30)
                        } label: {
                            Label("Clear Old (30d+)", systemImage: "trash")
                        }
                        
                        Button(role: .destructive) {
                            vm.clearAllAlerts()
                        } label: {
                            Label("Clear All", systemImage: "trash.fill")
                        }
                    } label: {
                        Label("More", systemImage: "ellipsis.circle")
                            .font(.system(size: 18 * accessibility.fontSizeMultiplier))
                    }
                    .accessibilityLabel("Notification options")
                    .accessibilityHint("Open menu to manage notifications")
                }
            }
            .sheet(isPresented: $showPreferences) {
                NotificationPreferencesSheet()
            }
            .sheet(isPresented: $showFilterSheet) {
                NotificationFilterSheet(filters: $filters, categoryCounts: categoryCounts)
            }
            .refreshable {
                vm.generateAlerts()
            }
        }
    }
}

// MARK: - Notification Filter Chip (Accessibility Enabled)

struct NotificationFilterChip: View {
    let title: String
    let icon: String
    let color: Color
    let accessibility: AccessibilityManager
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 10 * accessibility.fontSizeMultiplier))
            Text(title)
                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12 * accessibility.fontSizeMultiplier))
            }
            .accessibilityLabel("Remove \(title) filter")
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
        .foregroundColor(accessibility.highContrastMode ? .white : color)
    }
}

// MARK: - Notification Filter Sheet (Accessibility Enabled)

struct NotificationFilterSheet: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Binding var filters: NotificationFilters
    let categoryCounts: [MifugoAlert.AlertCategory: Int]
    @Environment(\.dismiss) private var dismiss
    @State private var tempFilters: NotificationFilters
    
    init(filters: Binding<NotificationFilters>, categoryCounts: [MifugoAlert.AlertCategory: Int]) {
        self._filters = filters
        self.categoryCounts = categoryCounts
        self._tempFilters = State(initialValue: filters.wrappedValue)
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: Theme.Spacing.lg) {
                        StatusCardLarge(
                            title: "All Notifications",
                            icon: "envelope",
                            color: .gray,
                            isSelected: tempFilters.status == .all,
                            count: categoryCounts.values.reduce(0, +),
                            accessibility: accessibility
                        ) {
                            tempFilters.status = .all
                        }
                        
                        StatusCardLarge(
                            title: "Unread Only",
                            icon: "envelope.badge",
                            color: Theme.green,
                            isSelected: tempFilters.status == .unread,
                            count: categoryCounts.values.reduce(0, +),
                            accessibility: accessibility
                        ) {
                            tempFilters.status = .unread
                        }
                        
                        StatusCardLarge(
                            title: "Read Only",
                            icon: "envelope.open",
                            color: .blue,
                            isSelected: tempFilters.status == .read,
                            count: categoryCounts.values.reduce(0, +),
                            accessibility: accessibility
                        ) {
                            tempFilters.status = .read
                        }
                    }
                    .padding(.vertical, Theme.Spacing.sm)
                } header: {
                    Text("Filter by Status")
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundColor(accessibility.highContrastMode ? .white : Theme.primaryText)
                }
                
                Section {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: Theme.Spacing.lg) {
                        ForEach(MifugoAlert.AlertCategory.allCases, id: \.self) { category in
                            CategoryCardLarge(
                                category: category,
                                count: categoryCounts[category] ?? 0,
                                isSelected: tempFilters.categories.contains(category),
                                accessibility: accessibility
                            ) {
                                if tempFilters.categories.contains(category) {
                                    tempFilters.categories.remove(category)
                                } else {
                                    tempFilters.categories.insert(category)
                                }
                            }
                        }
                    }
                    .padding(.vertical, Theme.Spacing.sm)
                } header: {
                    HStack {
                        Text("Categories")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                            .foregroundColor(accessibility.highContrastMode ? .white : Theme.primaryText)
                        Spacer()
                        if !tempFilters.categories.isEmpty {
                            Button("Clear All") {
                                withAnimation {
                                    tempFilters.categories.removeAll()
                                }
                            }
                            .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                            .foregroundColor(Theme.red)
                        }
                    }
                }
                
                Section {
                    VStack(spacing: Theme.Spacing.md) {
                        ForEach(DateRange.allCases, id: \.self) { range in
                            DateRangeCard(
                                range: range,
                                isSelected: tempFilters.dateRange == range,
                                accessibility: accessibility
                            ) {
                                tempFilters.dateRange = range
                            }
                        }
                    }
                    .padding(.vertical, Theme.Spacing.sm)
                } header: {
                    Text("Date Range")
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundColor(accessibility.highContrastMode ? .white : Theme.primaryText)
                }
                
                Section {
                    Button {
                        withAnimation {
                            tempFilters.clearAll()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Image(systemName: "xmark.circle")
                                .font(.system(size: 20 * accessibility.fontSizeMultiplier))
                            Text("Clear All Filters")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                            Spacer()
                        }
                        .foregroundColor(Theme.blue)
                        .padding(.vertical, Theme.Spacing.md)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear all filters")
                    .accessibilityHint("Removes all applied filters")
                }
                .listRowBackground(Color.clear)
            }
            .listStyle(.insetGrouped)
            .background(accessibility.highContrastMode ? Theme.darkGreen : Color.clear)
            .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
            .navigationTitle("Filter Notifications")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.secondaryText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        filters = tempFilters
                        dismiss()
                    }
                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundColor(accessibility.highContrastMode ? .white : Theme.green)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Large Status Card (Accessibility Enabled)

struct StatusCardLarge: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let count: Int
    let accessibility: AccessibilityManager
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.lg) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(color.opacity(isSelected ? 0.2 : 0.1))
                        .frame(width: 56, height: 56)
                    Image(systemName: icon)
                        .font(.system(size: 28 * accessibility.fontSizeMultiplier))
                        .foregroundColor(isSelected ? color : (accessibility.highContrastMode ? .white : Theme.secondaryText))
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 18 * accessibility.fontSizeMultiplier, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? color : (accessibility.highContrastMode ? .white : Theme.primaryText))
                    
                    if count > 0 {
                        Text("\(count) notification\(count == 1 ? "" : "s")")
                            .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                            .foregroundColor(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(color)
                        .font(.system(size: 28 * accessibility.fontSizeMultiplier))
                } else {
                    Circle()
                        .stroke(accessibility.highContrastMode ? Color.white : Theme.separator, lineWidth: 2)
                        .frame(width: 28, height: 28)
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(isSelected ? color.opacity(0.1) : (accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(isSelected ? color : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityHint("Tap to filter by \(title.lowercased())")
    }
}

// MARK: - Large Category Card (Accessibility Enabled)

struct CategoryCardLarge: View {
    let category: MifugoAlert.AlertCategory
    let count: Int
    let isSelected: Bool
    let accessibility: AccessibilityManager
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(category.color.opacity(isSelected ? 0.2 : 0.1))
                        .frame(width: 70, height: 70)
                    Image(systemName: category.icon)
                        .font(.system(size: 32 * accessibility.fontSizeMultiplier))
                        .foregroundColor(isSelected ? category.color : (accessibility.highContrastMode ? .white : Theme.secondaryText))
                }
                
                Text(category.displayName)
                    .font(.system(size: 16 * accessibility.fontSizeMultiplier, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? category.color : (accessibility.highContrastMode ? .white : Theme.primaryText))
                    .multilineTextAlignment(.center)
                
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium))
                        .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground)
                        .clipShape(Capsule())
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.lg)
            .padding(.horizontal, Theme.Spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(isSelected ? category.color.opacity(0.1) : (accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(isSelected ? category.color : Color.clear, lineWidth: 2.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(category.displayName) category")
        .accessibilityValue("\(count) notifications, \(isSelected ? "selected" : "not selected")")
    }
}

// MARK: - Date Range Card (Accessibility Enabled)

struct DateRangeCard: View {
    let range: DateRange
    let isSelected: Bool
    let accessibility: AccessibilityManager
    let action: () -> Void
    
    private var icon: String {
        switch range {
        case .all: return "infinity"
        case .today: return "sun.max"
        case .week: return "calendar.week"
        case .month: return "calendar.month"
        }
    }
    
    private var color: Color {
        switch range {
        case .all: return .gray
        case .today: return Theme.amber
        case .week: return .blue
        case .month: return .purple
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.lg) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(color.opacity(isSelected ? 0.2 : 0.1))
                        .frame(width: 50, height: 50)
                    Image(systemName: icon)
                        .font(.system(size: 24 * accessibility.fontSizeMultiplier))
                        .foregroundColor(isSelected ? color : (accessibility.highContrastMode ? .white : Theme.secondaryText))
                }
                
                Text(range.rawValue)
                    .font(.system(size: 18 * accessibility.fontSizeMultiplier, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? color : (accessibility.highContrastMode ? .white : Theme.primaryText))
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(color)
                        .font(.system(size: 24 * accessibility.fontSizeMultiplier))
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(isSelected ? color.opacity(0.1) : (accessibility.highContrastMode ? Theme.darkGreen : Theme.elevatedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(isSelected ? color : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(range.rawValue) date range")
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
    }
}

// MARK: - Empty State View (Accessibility Enabled)

struct EmptyAlertsView: View {
    let hasActiveFilters: Bool
    let accessibility: AccessibilityManager
    let onClearFilters: () -> Void
    
    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle" : "bell.slash")
                .font(.system(size: 60 * accessibility.fontSizeMultiplier))
                .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
            
            Text(hasActiveFilters ? "No matching notifications" : "No notifications")
                .font(.system(size: 28 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundColor(accessibility.highContrastMode ? .white : Theme.primaryText)
            
            Text(hasActiveFilters ? "Try adjusting your filters to see more results." : "You're all caught up!")
                .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                .foregroundColor(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                .multilineTextAlignment(.center)
            
            if hasActiveFilters {
                Button("Clear All Filters") {
                    onClearFilters()
                }
                .buttonStyle(.bordered)
                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                .tint(accessibility.highContrastMode ? .white : Theme.green)
                .accessibilityLabel("Clear all filters")
            }
        }
        .padding(Theme.Spacing.lg)
    }
}

// MARK: - Alert Row (Accessibility Enabled)

struct AlertRow: View {
    let alert: MifugoAlert
    let accessibility: AccessibilityManager
    let onTap: () -> Void
    
    private var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: alert.date, relativeTo: Date())
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(alert.category.color.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: alert.category.icon)
                        .font(.system(size: 20 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : alert.category.color)
                }
                
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    HStack {
                        Text(alert.title)
                            .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: alert.isRead ? .regular : .semibold))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        Spacer()
                        Text(timeAgo)
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText)
                    }
                    
                    Text(alert.subtitle)
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                        .lineLimit(2)
                    
                    HStack(spacing: Theme.Spacing.xs) {
                        Circle()
                            .fill(alert.category.color)
                            .frame(width: 4, height: 4)
                        Text(alert.category.displayName)
                            .font(.system(size: 9 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : alert.category.color)
                    }
                    .padding(.top, Theme.Spacing.xxs)
                }
                
                if !alert.isRead {
                    Circle()
                        .fill(Theme.green)
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(alert.title), \(alert.category.displayName) notification")
        .accessibilityValue("\(alert.subtitle), \(timeAgo), \(alert.isRead ? "read" : "unread")")
    }
}

// MARK: - Preferences Sheet (Accessibility Enabled)

struct NotificationPreferencesSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Choose which events MifugoCare should alert you about.")
                        .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                }

                Section {
                    PrefToggle(
                        icon: "syringe.fill", iconColor: Theme.red,
                        title: "Vaccination due",
                        subtitle: "Remind \(vm.notifPrefs.vaccinationLeadDays) day(s) before",
                        isOn: $vm.notifPrefs.vaccinationDue,
                        accessibility: accessibility
                    )
                    if vm.notifPrefs.vaccinationDue {
                        Stepper(
                            "Lead time: \(vm.notifPrefs.vaccinationLeadDays) day(s)",
                            value: $vm.notifPrefs.vaccinationLeadDays, in: 1...7
                        )
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                    PrefToggle(
                        icon: "cross.case.fill", iconColor: Theme.red,
                        title: "Illness flag",
                        subtitle: "Immediate alert when an animal is flagged unwell",
                        isOn: $vm.notifPrefs.illnessFlag,
                        accessibility: accessibility
                    )
                    PrefToggle(
                        icon: "heart.fill", iconColor: .pink,
                        title: "Breeding alert",
                        subtitle: "Heat detection, pregnancy checks",
                        isOn: $vm.notifPrefs.breedingAlert,
                        accessibility: accessibility
                    )
                } header: {
                    Label("Health", systemImage: "cross.case")
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                }

                Section {
                    PrefToggle(
                        icon: "scalemass.fill", iconColor: Theme.green,
                        title: "Weight check due",
                        subtitle: "When no weight recorded in 30 days",
                        isOn: $vm.notifPrefs.weightCheckDue,
                        accessibility: accessibility
                    )
                    PrefToggle(
                        icon: "chart.line.uptrend.xyaxis", iconColor: Theme.green,
                        title: "Weaning stage",
                        subtitle: "Triggered at 60 days of age",
                        isOn: $vm.notifPrefs.weaningStage,
                        accessibility: accessibility
                    )
                } header: {
                    Label("Growth", systemImage: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                }

                Section {
                    PrefToggle(
                        icon: "xmark.circle.fill", iconColor: Theme.amber,
                        title: "Overdue tasks",
                        subtitle: "Daily digest of all missed tasks",
                        isOn: $vm.notifPrefs.overdueTasks,
                        accessibility: accessibility
                    )
                    PrefToggle(
                        icon: "arrow.clockwise.circle.fill", iconColor: Theme.amber,
                        title: "Interval task reminder",
                        subtitle: "\(vm.notifPrefs.intervalTaskLeadDays) day(s) before due",
                        isOn: $vm.notifPrefs.intervalTaskReminder,
                        accessibility: accessibility
                    )
                    if vm.notifPrefs.intervalTaskReminder {
                        Stepper(
                            "Lead time: \(vm.notifPrefs.intervalTaskLeadDays) day(s)",
                            value: $vm.notifPrefs.intervalTaskLeadDays, in: 1...7
                        )
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                    PrefToggle(
                        icon: "fork.knife.circle.fill", iconColor: Theme.green,
                        title: "Feed schedule",
                        subtitle: "Alert per feeding window",
                        isOn: $vm.notifPrefs.feedSchedule,
                        accessibility: accessibility
                    )
                } header: {
                    Label("Tasks", systemImage: "checkmark.circle")
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                }

                Section {
                    PrefToggle(
                        icon: "person.fill.checkmark", iconColor: .purple,
                        title: "Trainer updates",
                        subtitle: "New template assigned or trainer note added",
                        isOn: $vm.notifPrefs.trainerUpdates,
                        accessibility: accessibility
                    )
                    PrefToggle(
                        icon: "cart.fill", iconColor: Theme.amber,
                        title: "Low stock alerts",
                        subtitle: "When a supply drops below its threshold",
                        isOn: $vm.notifPrefs.lowStock,
                        accessibility: accessibility
                    )
                } header: {
                    Label("Trainer & Supply", systemImage: "person.badge.clock")
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                }
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Color.clear)
            .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
            .navigationTitle("Notification Preferences")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                }
            }
        }
    }
}

// MARK: - Preference Toggle Row (Accessibility Enabled)

struct PrefToggle: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    let accessibility: AccessibilityManager

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                    .foregroundStyle(accessibility.highContrastMode ? .white : iconColor)
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(title)
                    .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                Text(subtitle)
                    .font(.system(size: 11 * accessibility.fontSizeMultiplier))
                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Theme.green)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue("\(isOn ? "enabled" : "disabled"), \(subtitle)")
    }
}

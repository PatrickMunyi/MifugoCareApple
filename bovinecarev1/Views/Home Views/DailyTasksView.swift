// MifugoCare — DailyTasksView.swift
// Daily task list with date strip, status rows, complete sheet, revised add-task wizard
// Klaxon Digital · April 2026

import SwiftUI

// MARK: - Daily Tasks View

struct DailyTasksView: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    @State private var showAddTask        = false
    @State private var selectedTask: CareTask?
    @State private var deleteTarget: CareTask?
    @State private var showDeleteScope    = false
    @State private var filterStatus: TaskStatus?     = nil
    @State private var filterCategory: TaskCategory? = nil
    @State private var showFilter         = false
    
    // Add this to force view refresh when accessibility changes
    @State private var refreshTrigger = false

    private func isCompletable(_ task: CareTask) -> Bool {
        let status = vm.effectiveStatus(for: task)
        guard status == .pending || status == .missed else { return false }
        if status == .missed { return Calendar.current.isDateInToday(task.scheduledTime) }
        return true
    }

    private var filteredTasks: [CareTask] {
        vm.tasksForSelectedDate.filter { task in
            let statusMatch: Bool = {
                guard let f = filterStatus else { return true }
                return vm.effectiveStatus(for: task) == f
            }()
            let catMatch: Bool = {
                guard let f = filterCategory else { return true }
                return vm.taskType(for: task)?.category == f
            }()
            return statusMatch && catMatch
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                DateStrip().padding(.bottom, Theme.Spacing.xs)
                Divider()

                if filterStatus != nil || filterCategory != nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.Spacing.sm) {
                            if let status = filterStatus {
                                TaskFilterChip(title: status.rawValue.capitalized,
                                                 icon: statusIcon(status),
                                                 color: statusColor(status)) { filterStatus = nil }
                            }
                            if let category = filterCategory {
                                TaskFilterChip(title: category.rawValue.capitalized,
                                                 icon: iconForCategory(category),
                                                 color: colorForCategory(category)) { filterCategory = nil }
                            }
                            Button("Clear All") { filterStatus = nil; filterCategory = nil }
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                .foregroundColor(Theme.secondaryText)
                        }
                        .padding(.horizontal, Theme.Spacing.lg)
                        .padding(.vertical, Theme.Spacing.xs)
                    }
                    .background(Theme.groupedBackground)
                }

                if filteredTasks.isEmpty {
                    EmptyTasksView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredTasks) { task in
                        TaskRow(task: task)
                            .onTapGesture { if isCompletable(task) { selectedTask = task } }
                            .listRowBackground(
                                vm.effectiveStatus(for: task) == .future
                                    ? Theme.groupedBackground.opacity(0.6)
                                    : Theme.cardBackground
                            )
                            .opacity(vm.effectiveStatus(for: task) == .future ? 0.55 : 1.0)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deleteTarget    = task
                                    showDeleteScope = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                    .listStyle(.insetGrouped)
                    .animation(accessibility.reduceMotion ? nil : .default, value: vm.tasks)
                }
            }
            .navigationTitle("Daily Tasks")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddTask = true } label: {
                        Label("Add Task", systemImage: "plus")
                            .foregroundStyle(Theme.green)
                    }
                    .accessibilityLabel("Add Task")
                    .accessibilityHint("Opens form to create a new task")
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button { showFilter = true } label: {
                        Label("Filter", systemImage: filterStatus != nil || filterCategory != nil
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                        .foregroundStyle(filterStatus != nil || filterCategory != nil ? Theme.green : Theme.secondaryText)
                    }
                    .accessibilityLabel("Filter Tasks")
                    .accessibilityHint("Filter tasks by status or category")
                }
            }
            .sheet(item: $selectedTask) { CompleteTaskSheet(task: $0) }
            .sheet(isPresented: $showAddTask) { AddTaskWizard() }
            .sheet(isPresented: $showFilter)  {
                FilterSheet(selectedStatus: $filterStatus, selectedCategory: $filterCategory)
            }
            .confirmationDialog(
                deleteDialogTitle,
                isPresented: $showDeleteScope,
                titleVisibility: .visible
            ) {
                if let task = deleteTarget {
                    if task.cadence == .daily || task.cadence == .interval {
                        Button("Delete this task only", role: .destructive) {
                            vm.deleteTask(id: task.id); deleteTarget = nil
                        }
                        Button("Delete this and all future tasks", role: .destructive) {
                            vm.deleteFutureTasks(from: task); deleteTarget = nil
                        }
                    } else {
                        Button("Delete task", role: .destructive) {
                            vm.deleteTask(id: task.id); deleteTarget = nil
                        }
                    }
                    Button("Cancel", role: .cancel) { deleteTarget = nil }
                }
            } message: {
                Text(deleteDialogMessage)
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier))
            }
            .onReceive(NotificationCenter.default.publisher(for: .accessibilitySettingsChanged)) { _ in
                // Force view refresh
                refreshTrigger.toggle()
            }
        }
    }

    private var deleteDialogTitle: String {
        guard let task = deleteTarget else { return "Delete Task" }
        return "Delete \"\(vm.taskType(for: task)?.name ?? "task")\"?"
    }

    private var deleteDialogMessage: String {
        guard let task = deleteTarget else { return "" }
        switch task.cadence {
        case .daily, .interval:
            return "Remove just this occurrence, or this and all future tasks in the series."
        case .scheduled, .adHoc:
            return "This task will be permanently removed."
        }
    }
}

// MARK: - Date Strip

struct DateStrip: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    private let calendar = Calendar.current
    private var dates: [Date] {
        (-3...10).compactMap { calendar.date(byAdding: .day, value: $0, to: Date()) }
    }
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.md) {
                    ForEach(dates, id: \.self) { date in
                        DateChip(date: date,
                                 isSelected: calendar.isDate(date, inSameDayAs: vm.selectedDate))
                            .id(date)
                            .onTapGesture { vm.selectedDate = date }
                    }
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
            }
            .onAppear { proxy.scrollTo(Date(), anchor: .center) }
        }
    }
}

struct DateChip: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let date: Date
    let isSelected: Bool
    private let cal = Calendar.current
    
    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text(weekday)
                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(isSelected ? .white : Theme.secondaryText)
            Text(day)
                .font(.system(size: 22 * accessibility.fontSizeMultiplier, weight: isSelected ? .bold : .semibold))
                .foregroundStyle(isSelected ? .white : Theme.primaryText)
        }
        .frame(width: 46, height: 60)
        .background(isSelected ? Theme.green : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(cal.isDateInToday(date) && !isSelected ? Theme.green : Color.clear, lineWidth: 1.5)
        )
        .accessibilityLabel("\(weekday) \(day)")
        .accessibilityHint(isSelected ? "Selected date" : "Tap to select this date")
    }
    private var day: String { String(cal.component(.day, from: date)) }
    private var weekday: String {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f.string(from: date)
    }
}

// MARK: - Task Row

struct TaskRow: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    let task: CareTask
    private var effectiveStatus: TaskStatus { vm.effectiveStatus(for: task) }
    private var tt: TaskType?   { vm.taskType(for: task) }
    private var animal: Animal? { vm.animals.first { $0.id == task.animalId } }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: statusIcon(effectiveStatus))
                .foregroundColor(statusColor(effectiveStatus))
                .frame(width: Theme.IconSize.md, height: Theme.IconSize.md)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(tt?.name ?? "Task")
                        .font(.system(size: 19 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(Theme.primaryText)
                    Spacer()
                    if task.cadence != .adHoc {
                        CadenceBadge(cadence: task.cadence, intervalDays: task.intervalDays)
                    }
                    StatusBadge(status: effectiveStatus)
                }
                HStack(spacing: Theme.Spacing.md) {
                    Label(animal?.name ?? "—", systemImage: "hare")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                    Label(timeString, systemImage: "clock")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                    Label(task.displayAssignee, systemImage: "person")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(tt?.name ?? "Task") for \(animal?.name ?? "unknown animal")")
        .accessibilityValue("Status: \(effectiveStatusLabel)")
    }
    
    private var effectiveStatusLabel: String {
        switch effectiveStatus {
        case .completed: return "completed"
        case .pending: return "pending"
        case .missed: return "missed"
        case .future: return "scheduled"
        }
    }
    
    private var timeString: String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: task.scheduledTime)
    }
}

// MARK: - Cadence Badge

struct CadenceBadge: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let cadence: TaskCadence
    let intervalDays: Int?
    
    private var label: String {
        switch cadence {
        case .daily: return "Daily"
        case .interval: return intervalDays.map { "\($0)d" } ?? "Interval"
        case .scheduled: return "Scheduled"
        case .adHoc: return ""
        }
    }
    private var color: Color {
        switch cadence {
        case .daily: return Theme.green
        case .interval: return Theme.amber
        case .scheduled: return Theme.blue
        case .adHoc: return Theme.secondaryText
        }
    }
    var body: some View {
        if cadence != .adHoc {
            Text(label)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(color)
                .padding(.horizontal, Theme.Spacing.sm)
                .padding(.vertical, 3)
                .background(color.opacity(0.12))
                .clipShape(Capsule())
        }
    }
}

// MARK: - Status Badge

struct StatusBadge: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let status: TaskStatus
    
    var body: some View {
        Text(label)
            .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, 3)
            .background(background)
            .clipShape(Capsule())
    }
    private var label: String {
        switch status {
        case .completed: return "Done"
        case .pending: return "Pending"
        case .missed: return "Missed"
        case .future: return "Scheduled"
        }
    }
    private var foreground: Color {
        switch status {
        case .completed: return Theme.green
        case .pending: return Theme.amber
        case .missed: return Theme.red
        case .future: return Theme.secondaryText
        }
    }
    private var background: Color { foreground.opacity(0.12) }
}

// MARK: - Complete Task Sheet (Partial - showing key changes)

struct CompleteTaskSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss
    let task: CareTask

    @State private var milkVolume = ""
    @State private var weightKg  = ""
    @State private var supplyQty  = ""
    @State private var notes     = ""
    @State private var completionError: String? = nil

    private var tt: TaskType?       { vm.taskType(for: task) }
    private var isMilking:  Bool    { tt?.category == .milking }
    private var isWeighing: Bool    { tt?.category == .weighing }
    private var linkedSupply: Supply? {
        guard let sid = tt?.defaultSupplyId else { return nil }
        return vm.supply(id: sid)
    }
    private var supplyOrphaned: Bool {
        guard let sid = tt?.defaultSupplyId, !sid.isEmpty else { return false }
        return vm.supply(id: sid) == nil
    }
    private var supplyBlocked: Bool {
        guard let s = linkedSupply, let qty = tt?.defaultSupplyQty else { return false }
        return s.currentStock < qty
    }
    private var costPreview: Double {
        guard let s = linkedSupply else { return 0 }
        return (Double(supplyQty) ?? tt?.defaultSupplyQty ?? 0) * s.unitCost
    }
    private var previousWeight: WeightRecord? { vm.latestWeight(for: task.animalId) }
    private static let shortDate: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f
    }()
    private var weightChange: String? {
        guard let prev = previousWeight, let current = Double(weightKg), current > 0 else { return nil }
        let diff = current - prev.weightKg
        return "\(diff >= 0 ? "+" : "")\(String(format: "%.1f", diff)) kg since \(Self.shortDate.string(from: prev.date))"
    }
    private var parsedMilk: Double? { Double(milkVolume).flatMap { $0 > 0 ? $0 : nil } }
    private var parsedWeight: Double? { Double(weightKg).flatMap { $0 > 0 ? $0 : nil } }
    private var parsedSupplyQty: Double? { Double(supplyQty).flatMap { $0 > 0 ? $0 : nil } }
    private var supplyExceeded: Bool {
        guard let s = linkedSupply, let qty = parsedSupplyQty else { return false }
        return qty > s.currentStock
    }
    private var canConfirm: Bool {
        guard !supplyBlocked, !supplyExceeded, !supplyOrphaned else { return false }
        if isMilking, parsedMilk == nil { return false }
        if isWeighing, parsedWeight == nil { return false }
        if linkedSupply != nil, parsedSupplyQty == nil { return false }
        return true
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Task", value: tt?.name ?? "—")
                    LabeledContent("Animal", value: vm.animals.first { $0.id == task.animalId }?.name ?? "—")
                    LabeledContent("Assignee", value: task.displayAssignee)
                    if vm.effectiveStatus(for: task) == .missed {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Theme.amber)
                            Text("This task was missed — completing it now will be recorded.")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                }
                if supplyOrphaned {
                    Section {
                        HStack {
                            Image(systemName: "xmark.octagon.fill")
                                .foregroundStyle(Theme.red)
                            Text("This task's supply has been deleted. Edit the task type to remove or replace it.")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(Theme.red)
                        }
                    }
                }
                if isMilking {
                    Section("Milk Volume") {
                        HStack {
                            TextField("0.0", text: $milkVolume)
                                .keyboardType(.decimalPad)
                            Text("litres")
                                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        Text("Required before this task can be completed.")
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                if isWeighing {
                    Section {
                        HStack {
                            TextField("0.0", text: $weightKg)
                                .keyboardType(.decimalPad)
                            Text("kg")
                                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        if let prev = previousWeight {
                            LabeledContent("Last Weight") {
                                VStack(alignment: .trailing, spacing: Theme.Spacing.xxs) {
                                    Text("\(String(format: "%.1f", prev.weightKg)) kg")
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium, design: .monospaced))
                                        .foregroundStyle(Theme.primaryText)
                                    Text(prev.date, style: .date)
                                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                        .foregroundStyle(Theme.secondaryText)
                                }
                            }
                        }
                        if let change = weightChange {
                            HStack(spacing: Theme.Spacing.xs) {
                                Image(systemName: change.hasPrefix("+") ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                                    .foregroundStyle(change.hasPrefix("+") ? Theme.green : Theme.amber)
                                Text(change)
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(Theme.secondaryText)
                            }
                        }
                    } header: {
                        Text("Weight")
                            .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                    } footer: {
                        Text("Weight is saved to this animal's growth history. Enter a weight to enable completion.")
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                if let supply = linkedSupply {
                    Section {
                        LabeledContent("Supply", value: supply.name)
                        LabeledContent("Stock", value: "\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName)")
                        HStack {
                            TextField("\(String(format: "%.1f", tt?.defaultSupplyQty ?? 0))", text: $supplyQty)
                                .keyboardType(.decimalPad)
                            Text(supply.unitOfMeasure.displayName)
                                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        LabeledContent("Cost Preview", value: "KES \(String(format: "%.2f", costPreview))")
                        if parsedSupplyQty == nil {
                            HStack {
                                Image(systemName: "info.circle.fill")
                                    .foregroundStyle(Theme.amber)
                                Text("Enter the quantity used to enable completion.")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(Theme.amber)
                            }
                        }
                        if supplyExceeded {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(Theme.amber)
                                Text("Entered quantity exceeds available stock.")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(Theme.amber)
                            }
                        } else if supplyBlocked {
                            HStack {
                                Image(systemName: "xmark.octagon.fill")
                                    .foregroundStyle(Theme.red)
                                Text("Out of stock — restock before completing.")
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(Theme.red)
                            }
                        }
                    } header: {
                        Text("Supply")
                            .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                    }
                }
                if let instructions = tt?.instructions, !instructions.isEmpty {
                    Section("Instructions") {
                        Text(instructions)
                            .font(.system(size: 16 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                Section("Notes (optional)") {
                    TextField("Add notes…", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .safeAreaInset(edge: .bottom) {
                MainActionBar {
                    MainActionButton(
                        title: "Confirm Complete",
                        isEnabled: canConfirm,
                        action: confirm
                    )
                }
            }
            .navigationTitle("Complete Task")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityLabel("Cancel")
                        .accessibilityHint("Dismisses the task completion form")
                }
            }
        }
        .presentationDetents([.large])
    }

    private func confirm() {
        vm.completeTask(
            task,
            milkVolume: Double(milkVolume),
            weightKg: Double(weightKg),
            supplyId: tt?.defaultSupplyId,
            supplyQty: Double(supplyQty) ?? tt?.defaultSupplyQty,
            notes: notes.isEmpty ? nil : notes
        )
        dismiss()
    }
}

// MARK: - Task Filter Chip

struct TaskFilterChip: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
            Text(title)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
            Button(action: action) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                    .foregroundColor(Theme.secondaryText)
            }
            .accessibilityLabel("Remove filter")
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(color.opacity(0.1))
        .foregroundColor(color)
        .clipShape(Capsule())
    }
}

// MARK: - Add Task Wizard (Partial - showing key changes)

struct AddTaskWizard: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var step = 1
    @State private var selectedTaskTypeId = ""
    @State private var showNewTaskType    = false
    @State private var editingTaskType: TaskType? = nil
    @State private var taskTypeToDelete: TaskType? = nil
    @State private var showingDeleteConfirmation = false

    @State private var cadence: TaskCadence = .daily
    @State private var dailyWindowDays      = 30
    @State private var dailyTime            = defaultTime(hour: 6)
    @State private var intervalDays         = 30
    @State private var intervalStartDate    = Date()
    @State private var intervalTime         = defaultTime(hour: 6)
    @State private var scheduledDate        = Date()
    @State private var scheduledTime        = defaultTime(hour: 6)
    @State private var scheduledRepeat: ScheduledRepeat = .once

    @State private var selectedAnimalId = ""
    @State private var assignedTo       = ""

    enum ScheduledRepeat: String, CaseIterable { case once = "Once"; case monthly = "Monthly"; case annually = "Annually" }

    private var canSave: Bool { !selectedAnimalId.isEmpty && !selectedTaskTypeId.isEmpty }

    private static func defaultTime(hour: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.groupedBackground.ignoresSafeArea()
                Group {
                    switch step {
                    case 1:  step1View
                    case 2:  step2View
                    case 3:  step3View
                    default: step4View
                    }
                }
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if step > 1 {
                        Button("Back") { step -= 1 }
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(Theme.green)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .sheet(isPresented: $showNewTaskType) { NewTaskTypeSheet() }
        .sheet(item: $editingTaskType)       { EditTaskTypeSheet(taskType: $0) }
        .confirmationDialog(
            "Delete \"\(taskTypeToDelete?.name ?? "")\"?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            if let taskType = taskTypeToDelete {
                Button("Delete Task Type", role: .destructive) {
                    let pendingCount = vm.tasks.filter { $0.taskTypeId == taskType.id && $0.status != .completed }.count
                    vm.deleteTaskType(id: taskType.id)
                    print("Deleted task type '\(taskType.name)' and \(pendingCount) pending/future tasks")
                    taskTypeToDelete = nil
                    if selectedTaskTypeId == taskType.id {
                        selectedTaskTypeId = ""
                    }
                }
                Button("Cancel", role: .cancel) {
                    taskTypeToDelete = nil
                }
            }
        } message: {
            if let taskType = taskTypeToDelete {
                let pendingCount = vm.tasks.filter { $0.taskTypeId == taskType.id && $0.status != .completed }.count
                Text("This will delete the task type and \(pendingCount) pending/future task\(pendingCount == 1 ? "" : "s"). This action cannot be undone.")
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
            }
        }
    }

    private var stepTitle: String {
        ["", "New Task", "Task Type", "Cadence", "Details"][min(step, 4)]
    }

    // ── Step 1: Origin ───────────────────────────────────────────

    private var step1View: some View {
        ScrollView {
            VStack(spacing: 0) {
                StepProgressBar(current: 1, total: 4).padding(Theme.Spacing.xl)

                SectionHeaderLabel(text: "Start from")

                OriginOptionRow(icon: "text.badge.checkmark", iconColor: Theme.green,
                                title: "Task library", subtitle: "Browse curated task types by category") {
                    step = 2
                }
                OriginOptionRow(icon: "plus.circle.fill", iconColor: .purple,
                                title: "Create new task type", subtitle: "Define a custom task from scratch") {
                    showNewTaskType = true
                }

                SectionHeaderLabel(text: "Trainer templates").padding(.top, Theme.Spacing.sm)

                TrainerTemplateRow(trainerName: "Dr. Kamau", templateName: "Full calf lifecycle",
                                   taskCount: 24, color: Theme.amber) { }
                TrainerTemplateRow(trainerName: "Trainer Wanjiku", templateName: "Dairy heifer program",
                                   taskCount: 18, color: Theme.green) { }
            }
        }
    }

    // ── Step 2: Task Type ─────────────────────────────────────

    private var step2View: some View {
        List {
            Section {
                StepProgressBar(current: 2, total: 4)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                    .padding(.vertical, Theme.Spacing.sm)
            }

            ForEach(TaskCategory.allCases) { category in
                let types = vm.taskTypes.filter { $0.category == category }
                if !types.isEmpty {
                    Section("\(category.emoji) \(category.displayName)") {
                        ForEach(types) { tt in
                            TaskTypeOptionRow(tt: tt, isSelected: selectedTaskTypeId == tt.id) {
                                selectedTaskTypeId = tt.id
                                step = 3
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    taskTypeToDelete = tt
                                    showingDeleteConfirmation = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    editingTaskType = tt
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(Theme.amber)
                            }
                            .contextMenu {
                                Button {
                                    selectedTaskTypeId = tt.id
                                    step = 3
                                } label: {
                                    Label("Use this task type", systemImage: "checkmark.circle")
                                }
                                Divider()
                                Button {
                                    editingTaskType = tt
                                } label: {
                                    Label("Edit task type", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    taskTypeToDelete = tt
                                    showingDeleteConfirmation = true
                                } label: {
                                    Label("Delete task type", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    showNewTaskType = true
                } label: {
                    HStack(spacing: Theme.Spacing.md) {
                        ZStack {
                            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                                .fill(Theme.green.opacity(0.12))
                                .frame(width: 40, height: 40)
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(Theme.green)
                        }
                        Text("Create new task type")
                            .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium))
                            .foregroundStyle(Theme.green)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(Theme.tertiaryText)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .listStyle(.insetGrouped)
    }

    // ── Step 3: Cadence ───────────────────────────────────────────

    private var step3View: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.md) {
                StepProgressBar(current: 3, total: 4)
                    .padding(.horizontal, Theme.Spacing.xl)
                    .padding(.top, Theme.Spacing.xl)

                CadenceCard(isSelected: cadence == .daily, icon: "repeat",
                            iconColor: Theme.green, title: "Daily",
                            subtitle: "Runs every day for a set window") { cadence = .daily } content: {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        HStack {
                            Text("Window")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            Text("\(dailyWindowDays) days")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .bold))
                                .foregroundStyle(Theme.green)
                        }
                        Slider(value: Binding(get: { Double(dailyWindowDays) }, set: { dailyWindowDays = Int($0) }),
                               in: 7...90, step: 1).tint(Theme.green)
                        HStack {
                            Text("7d")
                                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            Text("90d")
                                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        HStack {
                            Text("Reminder time")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            DatePicker("", selection: $dailyTime, displayedComponents: .hourAndMinute)
                                .labelsHidden().scaleEffect(0.9)
                        }
                    }
                }

                CadenceCard(isSelected: cadence == .interval, icon: "arrow.clockwise",
                            iconColor: Theme.amber, title: "Interval",
                            subtitle: "Repeats every N days — deworming, hoof trimming, weight checks") { cadence = .interval } content: {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        HStack {
                            Text("Repeat every")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            Text("\(intervalDays) days")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .bold))
                                .foregroundStyle(Theme.amber)
                        }
                        Slider(value: Binding(get: { Double(intervalDays) }, set: { intervalDays = Int($0) }),
                               in: 15...90, step: 1).tint(Theme.amber)
                        HStack(spacing: Theme.Spacing.sm) {
                            ForEach([15, 30, 45, 60, 90], id: \.self) { d in
                                Button("\(d)d") { intervalDays = d }
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(intervalDays == d ? .white : Theme.primaryText)
                                    .padding(.horizontal, Theme.Spacing.md)
                                    .padding(.vertical, Theme.Spacing.xs)
                                    .background(intervalDays == d ? Theme.amber : Theme.cardBackground)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(Theme.separator.opacity(0.4),
                                                              lineWidth: intervalDays == d ? 0 : 0.5))
                            }
                        }
                        DatePicker("Start date", selection: $intervalStartDate, displayedComponents: .date)
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        HStack {
                            Text("Reminder time")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            DatePicker("", selection: $intervalTime, displayedComponents: .hourAndMinute)
                                .labelsHidden().scaleEffect(0.9)
                        }
                    }
                }

                CadenceCard(isSelected: cadence == .scheduled, icon: "calendar",
                            iconColor: Theme.blue, title: "Scheduled",
                            subtitle: "Fixed date — vaccinations, compliance checks, breeding events") { cadence = .scheduled } content: {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        DatePicker("Date", selection: $scheduledDate, displayedComponents: .date)
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        HStack {
                            Text("Time")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            DatePicker("", selection: $scheduledTime, displayedComponents: .hourAndMinute)
                                .labelsHidden().scaleEffect(0.9)
                        }
                        HStack {
                            Text("Repeat")
                                .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            Picker("", selection: $scheduledRepeat) {
                                ForEach(ScheduledRepeat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                            }
                            .pickerStyle(.segmented).frame(width: 200)
                        }
                    }
                }

                Button { step = 4 } label: {
                    HStack {
                        Spacer()
                        Text("Next — Set details")
                            .font(.system(size: 19 * accessibility.fontSizeMultiplier, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .padding(.vertical, Theme.Spacing.md)
                    .background(Theme.green)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                }
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.bottom, Theme.Spacing.xl)
                .accessibilityLabel("Next Step")
                .accessibilityHint("Proceed to task details")
            }
        }
    }

    // ── Step 4: Details ───────────────────────────────────────────

    private var step4View: some View {
        Form {
            Section {
                StepProgressBar(current: 4, total: 4)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                    .padding(.vertical, Theme.Spacing.sm)
            }
            Section("Summary") {
                if let tt = vm.taskTypes.first(where: { $0.id == selectedTaskTypeId }) {
                    LabeledContent("Task type", value: tt.name)
                }
                LabeledContent("Cadence", value: cadenceSummary)
            }
            Section("Animal") {
                Picker("Animal", selection: $selectedAnimalId) {
                    Text("Select…").tag("")
                    ForEach(vm.activeAnimals) { a in Text(a.name).tag(a.id) }
                }
                .pickerStyle(.menu)
            }
            Section("Assignee") {
                TextField("Farm worker name (optional — defaults to Me)", text: $assignedTo)
            }
            Section {
                Button {
                    saveTask(); dismiss()
                } label: {
                    HStack {
                        Spacer()
                        Text("Schedule Task")
                            .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .bold))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .padding(.vertical, Theme.Spacing.lg)
                    .background(canSave ? Theme.green : Color.gray)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                }
                .disabled(!canSave)
                .listRowBackground(Color.clear)
                .listRowInsets(.init())
                .accessibilityLabel("Schedule Task")
                .accessibilityHint(canSave ? "Creates the scheduled task" : "Please select animal, assignee, and task type")
            }
        }
    }

    private var cadenceSummary: String {
        switch cadence {
        case .daily:     return "Daily for \(dailyWindowDays) days"
        case .interval:  return "Every \(intervalDays) days"
        case .scheduled:
            return "\(scheduledRepeat.rawValue) · \(scheduledDate.formatted(date: .abbreviated, time: .omitted))"
        case .adHoc:     return "Today only"
        }
    }

    private func saveTask() {
        let cal = Calendar.current
        let assignee = CareTask.normalizedAssignee(assignedTo)
        switch cadence {
        case .daily:
            let tc = cal.dateComponents([.hour, .minute], from: dailyTime)
            for day in 0..<dailyWindowDays {
                guard let date = cal.date(byAdding: .day, value: day, to: Date()),
                      let sched = cal.date(bySettingHour: tc.hour ?? 6, minute: tc.minute ?? 0, second: 0, of: date)
                else { continue }
                vm.addTask(CareTask(taskTypeId: selectedTaskTypeId, animalId: selectedAnimalId,
                                    assignedTo: assignee, scheduledTime: sched,
                                    status: sched <= Date() ? .pending : .future, cadence: .daily))
            }
        case .interval:
            let tc = cal.dateComponents([.hour, .minute], from: intervalTime)
            var current = intervalStartDate
            let end = cal.date(byAdding: .year, value: 1, to: intervalStartDate) ?? intervalStartDate
            while current <= end {
                if let sched = cal.date(bySettingHour: tc.hour ?? 6, minute: tc.minute ?? 0, second: 0, of: current) {
                    vm.addTask(CareTask(taskTypeId: selectedTaskTypeId, animalId: selectedAnimalId,
                                        assignedTo: assignee, scheduledTime: sched,
                                        status: sched <= Date() ? .pending : .future,
                                        cadence: .interval, intervalDays: intervalDays))
                }
                guard let next = cal.date(byAdding: .day, value: intervalDays, to: current) else { break }
                current = next
            }
        case .scheduled:
            let tc = cal.dateComponents([.hour, .minute], from: scheduledTime)
            let occurrences: [Date]
            switch scheduledRepeat {
            case .once:     occurrences = [scheduledDate]
            case .monthly:  occurrences = (0..<12).compactMap { cal.date(byAdding: .month, value: $0, to: scheduledDate) }
            case .annually: occurrences = (0..<3).compactMap  { cal.date(byAdding: .year, value: $0, to: scheduledDate) }
            }
            for date in occurrences {
                if let sched = cal.date(bySettingHour: tc.hour ?? 6, minute: tc.minute ?? 0, second: 0, of: date) {
                    vm.addTask(CareTask(taskTypeId: selectedTaskTypeId, animalId: selectedAnimalId,
                                        assignedTo: assignee, scheduledTime: sched,
                                        status: sched <= Date() ? .pending : .future, cadence: .scheduled))
                }
            }
        case .adHoc:
            vm.addTask(CareTask(taskTypeId: selectedTaskTypeId, animalId: selectedAnimalId,
                                assignedTo: assignee, scheduledTime: Date(),
                                status: .pending, cadence: .adHoc))
        }
    }
}

// MARK: - Edit Task Type Sheet (Partial)

struct EditTaskTypeSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss

    let taskType: TaskType

    @State private var name: String
    @State private var category: TaskCategory
    @State private var assignedTo: String
    @State private var instructions: String
    @State private var selectedSupplyId: String
    @State private var defaultQty: String
    @State private var showingDeleteConfirmation = false
    @State private var showingDeleteResult = false
    @State private var deletedTasksCount = 0

    init(taskType: TaskType) {
        self.taskType = taskType
        _name = State(initialValue: taskType.name)
        _category = State(initialValue: taskType.category)
        _assignedTo = State(initialValue: taskType.assignedTo ?? "")
        _instructions = State(initialValue: taskType.instructions ?? "")
        _selectedSupplyId = State(initialValue: taskType.defaultSupplyId ?? "")
        _defaultQty = State(initialValue: taskType.defaultSupplyQty.map { String($0) } ?? "1")
    }

    private var canSave: Bool { !name.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic info") {
                    TextField("Task type name", text: $name)
                    Picker("Category", selection: $category) {
                        ForEach(TaskCategory.allCases) { c in
                            Label {
                                Text(c.displayName)
                                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            } icon: {
                                Image(systemName: iconForCategory(c))
                                    .foregroundColor(colorForCategory(c))
                            }
                            .tag(c)
                        }
                    }
                }

                Section {
                    TextField("Default assignee (optional — defaults to Me)", text: $assignedTo)
                } header: {
                    Text("Default assignee")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                } footer: {
                    Text("Changing this will update all pending and future tasks of this type.")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }

                Section("Required supply (optional)") {
                    Picker("Supply", selection: $selectedSupplyId) {
                        Text("None").tag("")
                        ForEach(vm.supplies) { s in Text(s.name).tag(s.id) }
                    }
                    if !selectedSupplyId.isEmpty {
                        HStack {
                            TextField("Qty", text: $defaultQty).keyboardType(.decimalPad)
                            Text("per task")
                                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                }

                Section("Instructions (optional)") {
                    TextField("Step-by-step instructions…", text: $instructions, axis: .vertical)
                        .lineLimit(4...8)
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Label("Delete Task Type", systemImage: "trash")
                                .foregroundColor(Theme.red)
                            Spacer()
                        }
                    }
                } footer: {
                    Text("This will delete the task type and ALL pending/future tasks of this type. Completed tasks will remain for history.")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundColor(Theme.secondaryText)
                }

                Section {
                    Button {
                        let updated = TaskType(
                            id: taskType.id,
                            name: name,
                            category: category,
                            assignedTo: assignedTo.isEmpty ? nil : assignedTo,
                            instructions: instructions.isEmpty ? nil : instructions,
                            defaultSupplyId: selectedSupplyId.isEmpty ? nil : selectedSupplyId,
                            defaultSupplyQty: Double(defaultQty)
                        )
                        vm.updateTaskType(updated)
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Save Changes", systemImage: "checkmark.circle.fill")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(.vertical, Theme.Spacing.md)
                        .background(canSave ? colorForCategory(category) : Color.gray)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    }
                    .disabled(!canSave)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                }
            }
            .navigationTitle("Edit Task Type")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .confirmationDialog(
                "Delete \"\(taskType.name)\"?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Task Type", role: .destructive) {
                    let tasksToDelete = vm.tasks.filter { t in
                        t.taskTypeId == taskType.id && t.status != .completed
                    }
                    deletedTasksCount = tasksToDelete.count
                    vm.deleteTaskType(id: taskType.id)
                    showingDeleteResult = true
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                let pendingCount = vm.tasks.filter { $0.taskTypeId == taskType.id && $0.status != .completed }.count
                Text("This will delete the task type and \(pendingCount) pending/future task\(pendingCount == 1 ? "" : "s"). This action cannot be undone.")
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
            }
            .alert("Task Type Deleted", isPresented: $showingDeleteResult) {
                Button("OK") { dismiss() }
            } message: {
                Text("Deleted \"\(taskType.name)\" and \(deletedTasksCount) pending/future task\(deletedTasksCount == 1 ? "" : "s").")
                    .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
            }
        }
    }
}

// MARK: - Filter Sheet

struct FilterSheet: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    @Binding var selectedStatus: TaskStatus?
    @Binding var selectedCategory: TaskCategory?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Status") {
                    Button { selectedStatus = nil; dismiss() } label: {
                        Label("All Statuses", systemImage: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundColor(Theme.secondaryText)
                    }
                    ForEach(TaskStatus.allCases, id: \.self) { s in
                        HStack {
                            Label {
                                Text(s.rawValue.capitalized)
                                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            } icon: {
                                Image(systemName: statusIcon(s)).foregroundColor(statusColor(s))
                            }
                            Spacer()
                            if selectedStatus == s {
                                Image(systemName: "checkmark")
                                    .foregroundColor(Theme.green)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { selectedStatus = s; dismiss() }
                    }
                }
                Section("Category") {
                    Button { selectedCategory = nil; dismiss() } label: {
                        Label("All Categories", systemImage: "square.grid.2x2")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundColor(Theme.secondaryText)
                    }
                    ForEach(TaskCategory.allCases, id: \.self) { c in
                        HStack {
                            Label {
                                Text(c.rawValue.capitalized)
                                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            } icon: {
                                Image(systemName: iconForCategory(c))
                                    .foregroundColor(colorForCategory(c))
                            }
                            Spacer()
                            if selectedCategory == c {
                                Image(systemName: "checkmark")
                                    .foregroundColor(Theme.green)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedCategory = selectedCategory == c ? nil : c
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Filter Tasks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }
}

// MARK: - New Task Type Sheet

struct NewTaskTypeSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var category: TaskCategory = .feeding
    @State private var assignedTo = ""
    @State private var instructions = ""
    @State private var selectedSupplyId = ""
    @State private var defaultQty = "1"

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic info") {
                    TextField("Task type name", text: $name)
                    Picker("Category", selection: $category) {
                        ForEach(TaskCategory.allCases) { c in
                            Label {
                                Text(c.displayName)
                                    .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                            } icon: {
                                Image(systemName: iconForCategory(c))
                                    .foregroundColor(colorForCategory(c))
                            }.tag(c)
                        }
                    }
                    TextField("Default assignee (optional)", text: $assignedTo)
                }
                Section("Required supply (optional)") {
                    Picker("Supply", selection: $selectedSupplyId) {
                        Text("None").tag("")
                        ForEach(vm.supplies) { s in Text(s.name).tag(s.id) }
                    }
                    if !selectedSupplyId.isEmpty {
                        HStack {
                            TextField("1", text: $defaultQty).keyboardType(.decimalPad)
                            Text("per task")
                                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .regular))
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                }
                Section("Instructions (optional)") {
                    TextField("Step-by-step instructions…", text: $instructions, axis: .vertical)
                        .lineLimit(4...8)
                }
                Section {
                    Button {
                        vm.addTaskType(TaskType(name: name, category: category,
                                                assignedTo: assignedTo.isEmpty ? nil : assignedTo,
                                                instructions: instructions.isEmpty ? nil : instructions,
                                                defaultSupplyId: selectedSupplyId.isEmpty ? nil : selectedSupplyId,
                                                defaultSupplyQty: Double(defaultQty)))
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Save Task Type", systemImage: iconForCategory(category))
                                .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(.vertical, Theme.Spacing.xl)
                        .background(name.isEmpty ? Color.gray : colorForCategory(category))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    }
                    .disabled(name.isEmpty)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                }
            }
            .navigationTitle("New Task Type")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }
}

// MARK: - Wizard Sub-components

struct StepProgressBar: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let current: Int
    let total: Int
    
    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(1...total, id: \.self) { i in
                    Capsule()
                        .fill(i <= current ? Theme.green : Theme.separator)
                        .frame(height: 4)
                        .animation(accessibility.reduceMotion ? nil : .easeInOut, value: current)
                }
            }
            Text("Step \(current) of \(total)")
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                .foregroundStyle(Theme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

struct SectionHeaderLabel: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let text: String
    
    var body: some View {
        Text(text)
            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .semibold))
            .foregroundStyle(Theme.secondaryText)
            .textCase(.uppercase)
            .tracking(0.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.xs)
    }
}

struct OriginOptionRow: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(iconColor.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: Theme.IconSize.md))
                        .foregroundStyle(iconColor)
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(title)
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(Theme.primaryText)
                    Text(subtitle)
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.tertiaryText)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.md)
            .background(Theme.cardBackground)
        }
        .buttonStyle(.plain)
    }
}

struct TrainerTemplateRow: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let trainerName: String
    let templateName: String
    let taskCount: Int
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(color.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: "person.fill.checkmark")
                        .font(.system(size: Theme.IconSize.md))
                        .foregroundStyle(color)
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(templateName)
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(Theme.primaryText)
                    Text("By \(trainerName) · \(taskCount) tasks")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Text("Template")
                    .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .semibold))
                    .foregroundStyle(color)
                    .padding(.horizontal, Theme.Spacing.sm)
                    .padding(.vertical, 3)
                    .background(color.opacity(0.12))
                    .clipShape(Capsule())
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.tertiaryText)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.md)
            .background(Theme.cardBackground)
        }
        .buttonStyle(.plain)
    }
}

struct TaskTypeOptionRow: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let tt: TaskType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(colorForCategory(tt.category).opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: iconForCategory(tt.category))
                        .foregroundStyle(colorForCategory(tt.category))
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(tt.name)
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .medium))
                        .foregroundStyle(Theme.primaryText)
                    if let sid = tt.defaultSupplyId, !sid.isEmpty {
                        Text("Has required supply")
                            .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "chevron.right")
                    .foregroundStyle(isSelected ? Theme.green : Theme.secondaryText)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.md)
            .background(Theme.cardBackground)
        }
        .buttonStyle(.plain)
    }
}

struct CadenceCard<Content: View>: View {
    @StateObject private var accessibility = AccessibilityManager.shared
    let isSelected: Bool
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let onSelect: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onSelect) {
                HStack(spacing: Theme.Spacing.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .fill(iconColor.opacity(0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: icon)
                            .font(.system(size: 17))
                            .foregroundStyle(iconColor)
                    }
                    VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                        Text(title)
                            .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                            .foregroundStyle(Theme.primaryText)
                        Text(subtitle)
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(Theme.secondaryText)
                    }
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? iconColor : Theme.separator)
                        .font(.system(size: Theme.IconSize.md))
                }
                .padding(Theme.Spacing.md)
            }
            .buttonStyle(.plain)
            if isSelected {
                Divider()
                    .padding(.horizontal, Theme.Spacing.md)
                content
                    .padding(Theme.Spacing.md)
            }
        }
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(isSelected ? iconColor.opacity(0.5) : Theme.separator.opacity(0.3),
                        lineWidth: isSelected ? 1.5 : 0.5)
        )
        .padding(.horizontal, Theme.Spacing.lg)
        .animation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.2), value: isSelected)
    }
}

// MARK: - Empty State

struct EmptyTasksView: View {
    @EnvironmentObject var vm: AppViewModel
    @StateObject private var accessibility = AccessibilityManager.shared
    
    var body: some View {
        ContentUnavailableView(
            "No Tasks",
            systemImage: "checkmark.circle",
            description: Text("No tasks scheduled for \(vm.selectedDate, style: .date)")
        )
    }
}

// MARK: - Shared Helpers

func statusColor(_ status: TaskStatus) -> Color {
    switch status {
    case .pending: return Theme.amber
    case .completed: return Theme.green
    case .missed: return Theme.red
    case .future: return Theme.secondaryText
    }
}

func statusIcon(_ status: TaskStatus) -> String {
    switch status {
    case .pending: return "clock"
    case .completed: return "checkmark.circle"
    case .missed: return "xmark.circle"
    case .future: return "calendar"
    }
}

func iconForCategory(_ category: TaskCategory) -> String {
    switch category {
    case .feeding: return "fork.knife"
    case .milking: return "drop"
    case .breeding: return "heart"
    case .weighing: return "scalemass"
    case .treatment: return "cross.case"
    case .vaccination: return "syringe"
    case .welfare: return "hand.raised"
    }
}

func colorForCategory(_ category: TaskCategory) -> Color {
    switch category {
    case .feeding: return Theme.green
    case .milking: return Theme.blue
    case .breeding: return .pink
    case .weighing: return Theme.amber
    case .treatment: return Theme.red
    case .vaccination: return .purple
    case .welfare: return Theme.blue
    }
}

#Preview {
    DailyTasksView().environmentObject(AppViewModel())
}

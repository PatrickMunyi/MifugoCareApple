// MifugoCare — DailyTasksView.swift
// Daily task list with date strip, status rows, complete sheet, add-task wizard
// Klaxon Digital · March 2026

import SwiftUI

// MARK: - Daily Tasks Main


// MARK: - Daily Tasks

struct DailyTasksView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var showAddTask = false
    @State private var selectedTask: CareTask?
    @State private var filterStatus: TaskStatus? = nil
    @State private var filterCategory: TaskCategory? = nil
    @State private var showFilter = false
    
    // MARK: - Status Color Helper
    private func statusColor(_ status: TaskStatus) -> Color {
        switch status {
        case .pending:   return Color("MifugoOrange")
        case .completed: return Color("MifugoGreen")
        case .missed:    return Color("MifugoRed")
        case .future:    return .gray
        }
    }

    // MARK: - Status Icon Helper
    private func statusIcon(_ status: TaskStatus) -> String {
        switch status {
        case .pending:   return "clock"
        case .completed: return "checkmark.circle"
        case .missed:    return "xmark.circle"
        case .future:    return "calendar"
        }
    }

    // MARK: - Category Helpers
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

    /// A missed task is only completable if its scheduled date is today or in the future.
    private func isCompletable(_ task: CareTask) -> Bool {
        let status = vm.effectiveStatus(for: task)
        guard status == .pending || status == .missed else { return false }
        if status == .missed {
            return Calendar.current.isDateInToday(task.scheduledTime)
        }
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
                DateStrip()
                    .padding(.bottom, 4)
                Divider()

                
                if filterStatus != nil || filterCategory != nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            if let status = filterStatus {
                                ActiveFilterChip(
                                    title: status.rawValue.capitalized,
                                    icon: statusIcon(status),
                                    color: statusColor(status)
                                ) {
                                    filterStatus = nil
                                }
                            }
                            if let category = filterCategory {
                                ActiveFilterChip(
                                    title: category.rawValue.capitalized,
                                    icon: iconForCategory(category),
                                    color: colorForCategory(category)
                                ) {
                                    filterCategory = nil
                                }
                            }
                            Button("Clear All") {
                                filterStatus = nil
                                filterCategory = nil
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                    }
                    .background(Color(.systemGroupedBackground))
                }
                
                if filteredTasks.isEmpty {
                    EmptyTasksView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredTasks) { task in
                        TaskRow(task: task)
                            .onTapGesture {
                                if isCompletable(task) {
                                    selectedTask = task
                                }
                            }
                            .listRowBackground(
                                vm.effectiveStatus(for: task) == .future
                                    ? Color(.systemGroupedBackground).opacity(0.6)
                                    : Color(.systemBackground)
                            )
                            .opacity(vm.effectiveStatus(for: task) == .future ? 0.55 : 1.0)
                    }
                    .listStyle(.insetGrouped)
                    .animation(.default, value: vm.tasks)
                }
            }
            .navigationTitle("Daily Tasks")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddTask = true
                    } label: {
                        Label("Add Task", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showFilter = true
                    } label: {
                        Label(
                            "Filter",
                            systemImage: filterStatus != nil || filterCategory != nil
                                ? "line.3.horizontal.decrease.circle.fill"
                                : "line.3.horizontal.decrease.circle"
                        )
                    }
                }
            }
            .sheet(item: $selectedTask) { task in
                CompleteTaskSheet(task: task)
            }
            .sheet(isPresented: $showAddTask) {
                AddTaskWizard()
            }
            .sheet(isPresented: $showFilter) {
                FilterSheet(
                    selectedStatus: $filterStatus,
                    selectedCategory: $filterCategory
                )
            }
        }
    }
}

// MARK: - Date Strip

struct DateStrip: View {
    @EnvironmentObject var vm: AppViewModel
    private let calendar = Calendar.current
    private var dates: [Date] {
        (-3...10).compactMap { calendar.date(byAdding: .day, value: $0, to: Date()) }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(dates, id: \.self) { date in
                        DateChip(date: date, isSelected: calendar.isDate(date, inSameDayAs: vm.selectedDate))
                            .id(date)
                            .onTapGesture { vm.selectedDate = date }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .onAppear {
                proxy.scrollTo(Date(), anchor: .center)
            }
        }
    }
}

struct DateChip: View {
    let date: Date
    let isSelected: Bool
    private let cal = Calendar.current

    var body: some View {
        VStack(spacing: 4) {
            Text(weekday)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isSelected ? .white : .secondary)
            Text(day)
                .font(.system(size: 17, weight: isSelected ? .bold : .regular))
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .frame(width: 46, height: 60)
        .background(isSelected ? (Color("MifugoGreen")) : Color.clear)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(cal.isDateInToday(date) && !isSelected ? (Color("MifugoGreen")) : Color.clear, lineWidth: 1.5)
        )
    }

    private var day: String { String(cal.component(.day, from: date)) }
    private var weekday: String {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f.string(from: date)
    }
}

// MARK: - Task Row

struct TaskRow: View {
    @EnvironmentObject var vm: AppViewModel
    let task: CareTask

    private var effectiveStatus: TaskStatus { vm.effectiveStatus(for: task) }
    private var tt: TaskType? { vm.taskType(for: task) }
    private var animal: Animal? { vm.animals.first { $0.id == task.animalId } }

    var body: some View {
        HStack(spacing: 14) {
            // Status icon
            Image(systemName: statusIcon(effectiveStatus))
                .foregroundColor(statusColor(effectiveStatus))
                .frame(width: 20, height: 20)

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(tt?.name ?? "Task")
                        .font(.system(size: 18, weight: .semibold))
                    Spacer()
                    StatusBadge(status: effectiveStatus)
                }
                HStack(spacing: 12) {
                    Label(animal?.name ?? "—", systemImage: "hare")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Label(timeString, systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Label(task.assignedTo, systemImage: "person")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 6)
    }

    private var timeString: String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        return f.string(from: task.scheduledTime)
    }

    // MARK: - Helpers
    private func statusIcon(_ status: TaskStatus) -> String {
        switch status {
        case .pending:   return "clock"             // Pending
        case .completed: return "checkmark.circle"  // Completed
        case .missed:    return "xmark.circle"      // Missed
        case .future:    return "calendar"          // Future
        }
    }

    private func statusColor(_ status: TaskStatus) -> Color {
        switch status {
        case .pending:   return Color("MifugoOrange")
        case .completed: return Color("MifugoGreen")
        case .missed:    return Color("MifugoRed")
        case .future:    return .gray
        }
    }
}


// MARK: - Status Badge

struct StatusBadge: View {
    let status: TaskStatus
    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(background)
            .cornerRadius(20)
    }
    private var label: String {
        switch status {
        case .completed: return "Done"
        case .pending:   return "Pending"
        case .missed:    return "Missed"
        case .future:    return "Scheduled"
        }
    }
    private var foreground: Color {
        switch status {
        case .completed: return (Color("MifugoGreen"))
        case .pending:   return (Color("MifugoOrange"))
        case .missed:    return (Color("MifugoRed"))
        case .future:    return .secondary
        }
    }
    private var background: Color { foreground.opacity(0.12) }
}

// MARK: - Complete Task Sheet

struct CompleteTaskSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let task: CareTask

    @State private var milkVolume: String = ""
    @State private var weightKg: String = ""
    @State private var supplyQty: String = ""
    @State private var notes: String = ""

    private var tt: TaskType? { vm.taskType(for: task) }
    private var isMilking:  Bool { tt?.category == .milking }
    private var isWeighing: Bool { tt?.category == .weighing }
    private var linkedSupply: Supply? {
        guard let sid = tt?.defaultSupplyId else { return nil }
        return vm.supply(id: sid)
    }
    private var supplyBlocked: Bool {
        guard let s = linkedSupply, let qty = tt?.defaultSupplyQty else { return false }
        return s.currentStock < qty
    }
    private var costPreview: Double {
        guard let s = linkedSupply else { return 0 }
        let qty = Double(supplyQty) ?? tt?.defaultSupplyQty ?? 0
        return qty * s.unitCost
    }
    private var previousWeight: WeightRecord? {
        vm.latestWeight(for: task.animalId)
    }
    private static let shortDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    private var weightChange: String? {
        guard let prev = previousWeight, let current = Double(weightKg), current > 0 else { return nil }
        let diff = current - prev.weightKg
        let sign = diff >= 0 ? "+" : ""
        let dateStr = Self.shortDateFormatter.string(from: prev.date)
        return "\(sign)\(String(format: "%.1f", diff)) kg since \(dateStr)"
    }
    private var supplyExceeded: Bool {
        guard let s = linkedSupply else { return false }
        let entered = Double(supplyQty) ?? 0
        return entered > s.currentStock
    }

    private var supplyMissing: Bool {
        // Only applies if the task has a linked supply
        guard linkedSupply != nil else { return false }
        return supplyQty.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                // Task info
                Section {
                    LabeledContent("Task", value: tt?.name ?? "—")
                    LabeledContent("Animal", value: vm.animals.first { $0.id == task.animalId }?.name ?? "—")
                    LabeledContent("Assigned To", value: task.assignedTo)
                    if vm.effectiveStatus(for: task) == .missed {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Color("MifugoOrange"))
                            Text("This task was missed — completing it now will be recorded.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // Milking section
                if isMilking {
                    Section("Milk Volume") {
                        HStack {
                            TextField("0.0", text: $milkVolume)
                                .keyboardType(.decimalPad)
                            Text("litres")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // Weighing section
                if isWeighing {
                    Section {
                        HStack {
                            TextField("0.0", text: $weightKg)
                                .keyboardType(.decimalPad)
                            Text("kg")
                                .foregroundStyle(.secondary)
                        }
                        if let prev = previousWeight {
                            LabeledContent("Last Weight") {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(String(format: "%.1f", prev.weightKg)) kg")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(prev.date, style: .date)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        if let change = weightChange {
                            HStack(spacing: 6) {
                                Image(systemName: change.hasPrefix("+") ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                                    .foregroundStyle(change.hasPrefix("+") ? (Color("MifugoGreen")) : Color("MifugoOrange"))
                                Text(change)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Text("Weight")
                    } footer: {
                        Text("Weight is saved to this animal's growth history.")
                            .font(.caption)
                    }
                }

                // Supply section
                if let supply = linkedSupply {
                    Section {
                        LabeledContent("Supply", value: supply.name)
                        LabeledContent("Stock", value: "\(String(format: "%.1f", supply.currentStock)) \(supply.unitOfMeasure.displayName)")

                        HStack {
                            TextField("\(String(format: "%.1f", tt?.defaultSupplyQty ?? 0))", text: $supplyQty)
                                .keyboardType(.decimalPad)
                            Text(supply.unitOfMeasure.displayName)
                                .foregroundStyle(.secondary)
                        }

                        LabeledContent("Cost Preview", value: "KSh \(String(format: "%.2f", costPreview))")

                        if supplyExceeded {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(Color("MifugoOrange"))
                                Text("Entered quantity exceeds available stock.")
                                    .font(.caption)
                                    .foregroundStyle(Color("MifugoOrange"))
                            }
                        } else if supplyBlocked {
                            HStack {
                                Image(systemName: "xmark.octagon.fill")
                                    .foregroundStyle(Color("MifugoRed"))
                                Text("Out of stock — restock before completing.")
                                    .font(.caption)
                                    .foregroundStyle(Color("MifugoRed"))
                            }
                        }
                    } header: {
                        Text("Supply")
                    }
                   
                }

                // Instructions
                if let instructions = tt?.instructions, !instructions.isEmpty {
                    Section("Instructions") {
                        Text(instructions)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }

                // Notes
                Section("Notes (optional)") {
                    TextField("Add notes…", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                // Confirm
                Section {
                    Button {
                        let mv = Double(milkVolume)
                        let wk = Double(weightKg)
                        let sq = Double(supplyQty)
                        vm.completeTask(task,
                                        milkVolume: mv,
                                        weightKg: wk,
                                        supplyId: tt?.defaultSupplyId,
                                        supplyQty: sq ?? tt?.defaultSupplyQty,
                                        notes: notes.isEmpty ? nil : notes)
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Confirm Complete", systemImage: "checkmark.circle.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(.vertical, 15)
                        .background((supplyBlocked || supplyExceeded || supplyMissing) ? Color.gray : Color("MifugoGreen"))
                        .disabled(supplyBlocked || supplyExceeded || supplyMissing)

                        
                        .cornerRadius(4)
                    }
                    .background((supplyBlocked || supplyExceeded || supplyMissing) ? Color.gray : Color("MifugoGreen"))
                    .disabled(supplyBlocked || supplyExceeded || supplyMissing)

                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                }
            }
            .navigationTitle("Complete Task")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}

// MARK: - Add Task Wizard (3-step)

struct AddTaskWizard: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    enum ScheduleMode: String, CaseIterable {
        case daily = "Daily (30 days)"
        case scheduled = "Scheduled (one-off)"
        case adHoc = "Ad hoc (today)"
    }

    @State private var step = 1
    @State private var scheduleMode: ScheduleMode = .daily
    @State private var selectedTaskTypeId: String = ""
    @State private var showNewTaskType = false
    @State private var selectedAnimalId: String = ""
    @State private var assignedTo: String = ""
    @State private var scheduledDate = Date()
    @State private var scheduledTime = Date()

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case 1: step1
                case 2: step2
                default: step3
                }
            }
            .navigationTitle("Add Task — Step \(step) of 3")
            .navigationBarTitleDisplayMode(.large)
            
            .toolbar {
                // Back button stays on the left
                   if step > 1 {
                       ToolbarItem(placement: .navigationBarLeading) {
                           Button("Back") { step -= 1 }
                       }
                   }

                   // Cancel button moves to the right
                   ToolbarItem(placement: .navigationBarTrailing) {
                       Button("Cancel") { dismiss() }
                   }
            }
        }
        .sheet(isPresented: $showNewTaskType) {
            NewTaskTypeSheet()
        }
    }

    // Step 1 — Schedule mode
    private var step1: some View {
        Form {
            Section("How often?") {
                ForEach(ScheduleMode.allCases, id: \.self) { mode in
                    Button {
                        scheduleMode = mode
                        step = 2
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(mode.rawValue).foregroundStyle(.primary)
                            }
                            Spacer()
                            if scheduleMode == mode {
                                Image(systemName: "checkmark").foregroundStyle((Color("MifugoGreen")))
                            }
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
    }

    private var step2: some View {
        Form {
            ForEach(TaskCategory.allCases) { category in
                let types = vm.taskTypes.filter { $0.category == category }
                if !types.isEmpty {
                    Section("\(category.emoji) \(category.displayName)") {
                        ForEach(types) { tt in
                            Button {
                                selectedTaskTypeId = tt.id
                                step = 3
                            } label: {
                                HStack {
                                    Image(systemName: iconForCategory(category))
                                        .foregroundColor(colorForCategory(category))
                                    VStack(alignment: .leading) {
                                        Text(tt.name).foregroundStyle(.primary)
                                        if let sid = tt.defaultSupplyId,
                                           let s = vm.supply(id: sid) {
                                            Text("Requires: \(s.name)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.tertiary)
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
                    Label("Create New Task Type", systemImage: "plus.circle.fill")
                        .foregroundStyle(Color("MifugoGreen"))
                }
            }
        }
    }

    // Step 3 — Details
    private var step3: some View {
        Form {
            Section("Animal") {
                Picker("Animal", selection: $selectedAnimalId) {
                    Text("Select…").tag("")
                    ForEach(vm.activeAnimals) { a in
                        Text(a.name).tag(a.id)
                    }
                }
                .pickerStyle(.menu)
            }

            Section("Assignee") {
                TextField("Farm worker name", text: $assignedTo)
            }

            if scheduleMode == .scheduled {
                Section("Date & Time") {
                    DatePicker("Date", selection: $scheduledDate, displayedComponents: .date)
                    DatePicker("Time", selection: $scheduledTime, displayedComponents: .hourAndMinute)
                }
            } else if scheduleMode == .daily {
                Section("Daily Time") {
                    DatePicker("Time", selection: $scheduledTime, displayedComponents: .hourAndMinute)
                }
            }

            Section {
                Button {
                    saveTask()
                    dismiss()
                } label: {
                    HStack {
                        Spacer()
                        Text("Schedule Task")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .padding(.vertical, 15)
                    .background(selectedAnimalId.isEmpty || assignedTo.isEmpty ? Color.gray : (Color("MifugoGreen")))
                    .cornerRadius(4)
                }
                .disabled(selectedAnimalId.isEmpty || assignedTo.isEmpty || selectedTaskTypeId.isEmpty)
                .listRowBackground(Color.clear)
                .listRowInsets(.init())
            }
        }
    }

    private func saveTask() {
        switch scheduleMode {
        case .daily:
            vm.addDailyRepeatingTasks(taskTypeId: selectedTaskTypeId,
                                      animalId: selectedAnimalId,
                                      assignedTo: assignedTo,
                                      time: scheduledTime)
        case .scheduled:
            let cal = Calendar.current
            let dateComps = cal.dateComponents([.year, .month, .day], from: scheduledDate)
            let timeComps = cal.dateComponents([.hour, .minute], from: scheduledTime)
            var merged = DateComponents()
            merged.year = dateComps.year; merged.month = dateComps.month; merged.day = dateComps.day
            merged.hour = timeComps.hour; merged.minute = timeComps.minute
            let date = cal.date(from: merged) ?? Date()
            let task = CareTask(taskTypeId: selectedTaskTypeId, animalId: selectedAnimalId,
                                assignedTo: assignedTo, scheduledTime: date, status: .future)
            vm.addTask(task)
        case .adHoc:
            let task = CareTask(taskTypeId: selectedTaskTypeId, animalId: selectedAnimalId,
                                assignedTo: assignedTo, scheduledTime: Date(), status: .pending)
            vm.addTask(task)
        }
    }
}

// MARK: - New Task Type Sheet

struct NewTaskTypeSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var category: TaskCategory = .feeding
    @State private var assignedTo = ""
    @State private var instructions = ""
    @State private var selectedSupplyId = ""
    @State private var defaultQty: String = "1"

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Info") {
                    TextField("Task type name", text: $name)
                    Picker("Category", selection: $category) {
                        ForEach(TaskCategory.allCases) { c in
                            Label {
                                Text(c.displayName)
                            } icon: {
                                Image(systemName: iconForCategory(c))
                                    .foregroundColor(colorForCategory(c))
                            }
                            .tag(c)
                        }
                    }

                    TextField("Default assignee (optional)", text: $assignedTo)
                }


              

                Section("Required Supply (optional)") {
                    Picker("Supply", selection: $selectedSupplyId) {
                        Text("None").tag("")
                        ForEach(vm.supplies) { s in
                            Text(s.name).tag(s.id)
                        }
                    }
                    if !selectedSupplyId.isEmpty {
                        HStack {
                            TextField("1", text: $defaultQty)
                                .keyboardType(.decimalPad)
                            Text("per task")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Instructions (optional)") {
                    TextField("Step-by-step instructions…", text: $instructions, axis: .vertical)
                        .lineLimit(4...8)
                }

                Section {
                    Button {
                        let tt = TaskType(
                            name: name,
                            category: category,
                            assignedTo: assignedTo.isEmpty ? nil : assignedTo,
                            instructions: instructions.isEmpty ? nil : instructions,
                            defaultSupplyId: selectedSupplyId.isEmpty ? nil : selectedSupplyId,
                            defaultSupplyQty: Double(defaultQty)
                        )
                        vm.addTaskType(tt)
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Save Task Type", systemImage: iconForCategory(category))
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(.vertical, 20)
                        .background(name.isEmpty ? Color.gray : colorForCategory(category))
                        .cornerRadius(10)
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
                }
            }
        }
    }
}

// MARK: - Filter Sheet

struct FilterSheet: View {
    @Binding var selectedStatus: TaskStatus?
    @Binding var selectedCategory: TaskCategory?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // Status Section
                Section("Status") {
                    Button {
                        selectedStatus = nil
                        dismiss()
                    } label: {
                        Label("All Statuses", systemImage: "line.3.horizontal.decrease.circle")
                            .foregroundColor(.secondary)
                    }

                    ForEach(TaskStatus.allCases, id: \.self) { status in
                        HStack {
                            Label {
                                Text(status.rawValue.capitalized)
                            } icon: {
                                Image(systemName: statusIcon(status))
                                    .foregroundColor(statusColor(status))
                            }
                            Spacer()
                            if selectedStatus == status {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedStatus = status
                            dismiss()
                        }
                    }
                }

                // Category Section
                Section("Category") {
                    Button {
                        selectedCategory = nil
                        dismiss()
                    } label: {
                        Label("All Categories", systemImage: "square.grid.2x2")
                            .foregroundColor(.secondary)
                    }

                    ForEach(TaskCategory.allCases, id: \.self) { category in
                        HStack {
                            Label {
                                Text(category.rawValue.capitalized)
                            } icon: {
                                Image(systemName: iconForCategory(category))
                                    .foregroundColor(colorForCategory(category))
                            }
                            Spacer()
                            if selectedCategory == category {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedCategory == category {
                                selectedCategory = nil
                            } else {
                                selectedCategory = category
                            }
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
                }
            }
        }
    }
}

// MARK: - Helpers
private func statusColor(_ status: TaskStatus) -> Color {
    switch status {
    case .pending:   return Color("MifugoOrange")
    case .completed: return Color("MifugoGreen")
    case .missed:    return Color("MifugoRed")
    case .future:    return .gray
    }
}

private func statusIcon(_ status: TaskStatus) -> String {
    switch status {
    case .pending:   return "clock"
    case .completed: return "checkmark.circle"
    case .missed:    return "xmark.circle"
    case .future:    return "calendar"
    }
}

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



// MARK: - Empty State

struct EmptyTasksView: View {
    @EnvironmentObject var vm: AppViewModel
    var body: some View {
        ContentUnavailableView(
            "No Tasks",
            systemImage: "checkmark.circle",
            description: Text("No tasks scheduled for \(vm.selectedDate, style: .date)")
        )
    }
}
struct ActiveFilterChip: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
            Text(title)
                .font(.caption2)
            Button(action: action) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.1))
        .foregroundColor(color)
        .cornerRadius(12)
    }
}
#Preview {
    DailyTasksView().environmentObject(AppViewModel())
}

//
//  AnimalsView.swift
//  MifugoCare
//
//  Animal register with detail view and add/edit form
//  Klaxon Digital · March 2026
//

import SwiftUI
import Charts

// MARK: - Stage & Status Color Helpers

private func stageColor(_ stage: AnimalStage) -> Color {
    switch stage {
    case .calf:       return Theme.amber
    case .heifer:     return Theme.blue
    case .growth:     return Theme.lightGreen
    case .breeding:   return .pink
    case .dryCow:     return .purple
    case .production: return Theme.green
    case .bull:       return Theme.darkGreen
    }
}

private func statusColor(_ status: AnimalStatus) -> Color {
    switch status {
    case .healthy:             return Theme.green
    case .illWithTreatment:    return Theme.amber
    case .illWithoutTreatment: return Theme.red
    case .culled:              return Theme.secondaryText
    case .sold:                return Theme.secondaryText
    }
}

// MARK: - Animal Filter Chip (Accessibility Enabled)

struct AnimalFilterChip: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier))
            Text(title)
                .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
            Button(action: action) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 11 * accessibility.fontSizeMultiplier))
                    .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
            }
            .accessibilityLabel("Remove filter")
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(color.opacity(0.1))
        .foregroundColor(accessibility.highContrastMode ? .white : color)
        .clipShape(Capsule())
    }
}

// MARK: - Animals List

struct AnimalsView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @State private var showAddAnimal = false
    @State private var searchText = ""
    @State private var filterStage: AnimalStage? = nil
    @State private var filterStatus: AnimalStatus? = nil
    @State private var showFilter = false
    @State private var confirmDeleteAnimal: Animal?
    @State private var showDeleteConfirmation = false

    private var filtered: [Animal] {
        vm.animals.filter { a in
            let nameMatch   = searchText.isEmpty || a.name.localizedCaseInsensitiveContains(searchText)
            let stageMatch  = filterStage  == nil || a.stage  == filterStage
            let statusMatch = filterStatus == nil || a.status == filterStatus
            return nameMatch && stageMatch && statusMatch
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Active filter chips
                if filterStage != nil || filterStatus != nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.Spacing.sm) {
                            if let stage = filterStage {
                                AnimalFilterChip(
                                    title: stage.displayName,
                                    icon: stage.emoji,
                                    color: Theme.blue
                                ) { filterStage = nil }
                            }
                            if let status = filterStatus {
                                AnimalFilterChip(
                                    title: status.displayName,
                                    icon: "heart.fill",
                                    color: Theme.green
                                ) { filterStatus = nil }
                            }
                            Button("Clear All") {
                                filterStage  = nil
                                filterStatus = nil
                            }
                            .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundColor(accessibility.highContrastMode ? .white : Theme.secondaryText)
                        }
                        .padding(.horizontal, Theme.Spacing.lg)
                        .padding(.vertical, Theme.Spacing.xs)
                    }
                    .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
                }

                List(filtered) { animal in
                    NavigationLink(destination: AnimalDetailView(animal: animal)) {
                        AnimalRow(animal: animal)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            confirmDeleteAnimal = animal
                            showDeleteConfirmation = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .tint(Theme.red)
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            confirmDeleteAnimal = animal
                            showDeleteConfirmation = true
                        } label: {
                            Label("Delete Animal", systemImage: "trash")
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(animal.name), \(animal.breed)")
                    .accessibilityValue("Status: \(animal.status.displayName), Stage: \(animal.stage.displayName)")
                }
                .listStyle(.insetGrouped)
                .searchable(text: $searchText, prompt: "Search animals")
                .overlay {
                    if filtered.isEmpty {
                        ContentUnavailableView(
                            searchText.isEmpty ? "No Animals" : "No Results",
                            systemImage: searchText.isEmpty ? "hare" : "magnifyingglass",
                            description: Text(
                                searchText.isEmpty
                                    ? "Add your first animal to get started."
                                    : "Try a different name or adjust your filters."
                            )
                        )
                    }
                }
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
            .navigationTitle("Animals")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddAnimal = true } label: {
                        Label("Add Animal", systemImage: "plus")
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                    }
                    .accessibilityLabel("Add Animal")
                    .accessibilityHint("Opens form to add a new animal")
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button { showFilter = true } label: {
                        Label(
                            "Filter",
                            systemImage: filterStage != nil || filterStatus != nil
                                ? "line.3.horizontal.decrease.circle.fill"
                                : "line.3.horizontal.decrease.circle"
                        )
                        .foregroundStyle((filterStage != nil || filterStatus != nil) ? (accessibility.highContrastMode ? .white : Theme.green) : (accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText))
                    }
                    .accessibilityLabel("Filter Animals")
                    .accessibilityHint("Filter animals by stage or status")
                }
            }
            .sheet(isPresented: $showAddAnimal) { AnimalFormView(animal: nil) }
            .sheet(isPresented: $showFilter) {
                AnimalFilterSheet(selectedStage: $filterStage, selectedStatus: $filterStatus)
            }
            .confirmationDialog(
                "Delete \(confirmDeleteAnimal?.name ?? "Animal")?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Animal", role: .destructive) {
                    if let animal = confirmDeleteAnimal {
                        vm.deleteAnimal(id: animal.id)
                    }
                    confirmDeleteAnimal = nil
                }
                Button("Cancel", role: .cancel) {
                    confirmDeleteAnimal = nil
                }
            } message: {
                if let animal = confirmDeleteAnimal {
                    Text("This will permanently delete \"\(animal.name)\" and ALL associated tasks, milk records, weight records, and supply usage. This action cannot be undone.")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier))
                }
            }
        }
    }

    // MARK: - Animal Row (Accessibility Enabled)

    struct AnimalRow: View {
        @ObservedObject private var accessibility = AccessibilityManager.shared
        let animal: Animal

        var body: some View {
            HStack(spacing: Theme.Spacing.md) {
                if let data = animal.photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(accessibility.highContrastMode ? Color.white : Theme.separator, lineWidth: 1))
                } else {
                    ZStack {
                        Circle()
                            .fill(stageColor(animal.stage).opacity(0.15))
                            .frame(width: 44, height: 44)
                        Text(animal.stage.emoji)
                            .font(.system(size: 20 * accessibility.fontSizeMultiplier, weight: .regular))
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(animal.name)
                            .font(.system(size: 18 * accessibility.fontSizeMultiplier, weight: .semibold))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        StageBadge(stage: animal.stage)
                        if animal.status != .healthy {
                            Text(animal.status.displayName)
                                .font(.system(size: 10 * accessibility.fontSizeMultiplier, weight: .medium))
                                .foregroundStyle(.white)
                                .padding(.horizontal, Theme.Spacing.xs)
                                .padding(.vertical, 2)
                                .background(statusColor(animal.status))
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                        }
                    }
                    Text(animal.breed)
                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    Label(animal.location, systemImage: "mappin.circle.fill")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    if let tag = animal.tagNumber {
                        Text("Tag: \(tag)")
                            .font(.system(size: 11 * accessibility.fontSizeMultiplier, weight: .regular))
                            .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText)
                    }
                }
            }
            .padding(.vertical, Theme.Spacing.xs)
        }
    }

    // MARK: - Stage Badge

    struct StageBadge: View {
        @ObservedObject private var accessibility = AccessibilityManager.shared
        let stage: AnimalStage
        
        var body: some View {
            Text(stage.displayName)
                .font(.system(size: 10 * accessibility.fontSizeMultiplier, weight: .semibold))
                .foregroundStyle(accessibility.highContrastMode ? .white : stageColor(stage))
                .padding(.horizontal, Theme.Spacing.sm)
                .padding(.vertical, 2)
                .background(stageColor(stage).opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
        }
    }

    // MARK: - Animal Detail (Accessibility Enabled)

    struct AnimalDetailView: View {
        @EnvironmentObject var vm: AppViewModel
        @ObservedObject private var accessibility = AccessibilityManager.shared
        let animal: Animal
        @State private var showEdit = false
        @State private var confirmDeleteAnimal: Animal?
        @State private var showDeleteConfirmation = false
        @State private var navigateBack = false
        @Environment(\.dismiss) private var dismiss

        private var animalTasks: [CareTask] {
            vm.tasks.filter { $0.animalId == animal.id }.sorted { $0.scheduledTime > $1.scheduledTime }
        }
        private var milkHistory: [MilkRecord] {
            vm.milkRecords.filter { $0.animalId == animal.id }.sorted { $0.date > $1.date }
        }
        private var weightHistory: [WeightRecord] { vm.weightHistory(for: animal.id) }
        private var totalMilk: Double { milkHistory.reduce(0) { $0 + $1.volumeLitres } }

        var body: some View {
            List {
                // Header card
                Section {
                    VStack(spacing: Theme.Spacing.md) {
                        if let data = animal.photoData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 250)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                                        .stroke(accessibility.highContrastMode ? Color.white : Theme.separator, lineWidth: 1)
                                )
                        } else {
                            ZStack {
                                Circle()
                                    .fill(stageColor(animal.stage).opacity(0.15))
                                    .frame(width: 100, height: 100)
                                Text(animal.stage.emoji)
                                    .font(.system(size: 48 * accessibility.fontSizeMultiplier))
                            }
                        }
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            Text(animal.breed)
                                .font(.system(size: 15 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            StageBadge(stage: animal.stage)
                        }
                    }
                    .padding(.vertical, Theme.Spacing.sm)

                    LabeledContent("Location") {
                        Text(animal.location)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                    LabeledContent("Status") {
                        Text(animal.status.displayName)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                    LabeledContent("Tag Number") {
                        Text(animal.tagNumber ?? "—")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                    if let dob = animal.dateOfBirth {
                        LabeledContent("Date of Birth") {
                            Text(dob, format: .dateTime.day().month().year())
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        }
                    }
                    LabeledContent("Added") {
                        Text(animal.createdAt, format: .dateTime.day().month().year())
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                }

                // Stats
                Section("Statistics") {
                    LabeledContent("Total Tasks") {
                        Text("\(animalTasks.count)")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    }
                    LabeledContent("Completed") {
                        Text("\(animalTasks.filter { $0.status == .completed }.count)")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                    }
                    LabeledContent("Total Milk") {
                        Text("\(String(format: "%.1f", totalMilk)) L")
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.blue)
                    }
                    if let latest = weightHistory.last {
                        LabeledContent("Current Weight") {
                            Text("\(String(format: "%.1f", latest.weightKg)) kg")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                        }
                    }
                    if let gain = vm.weightGain(for: animal.id) {
                        let sign = gain >= 0 ? "+" : ""
                        LabeledContent("Weight Change") {
                            Text("\(sign)\(String(format: "%.1f", gain)) kg")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier, design: .monospaced))
                                .foregroundStyle(gain >= 0 ? Theme.green : Theme.amber)
                        }
                    }
                }

                // Weight history
                if !weightHistory.isEmpty {
                    Section {
                        WeightTrendChart(records: weightHistory, accessibility: accessibility)
                            .frame(height: 140)
                            .listRowInsets(EdgeInsets(top: Theme.Spacing.md, leading: Theme.Spacing.lg, bottom: Theme.Spacing.md, trailing: Theme.Spacing.lg))

                        ForEach(weightHistory.reversed().prefix(8)) { record in
                            HStack {
                                Image(systemName: "scalemass.fill")
                                    .foregroundStyle(Theme.green)
                                    .font(.system(size: 16 * accessibility.fontSizeMultiplier))
                                    .frame(width: Theme.IconSize.md)
                                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                                    Text("\(String(format: "%.1f", record.weightKg)) kg")
                                        .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold))
                                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                    Text(record.date, style: .date)
                                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                        .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                }
                                Spacer()
                                if let idx = weightHistory.firstIndex(where: { $0.id == record.id }), idx > 0 {
                                    let prev = weightHistory[idx - 1].weightKg
                                    let diff = record.weightKg - prev
                                    let sign = diff >= 0 ? "+" : ""
                                    Text("\(sign)\(String(format: "%.1f", diff)) kg")
                                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .bold))
                                        .foregroundStyle(diff >= 0 ? Theme.green : Theme.amber)
                                }
                            }
                        }
                    } header: {
                        Text("Weight History (\(weightHistory.count))")
                            .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .semibold))
                    }
                }

                // Task history
                Section("Recent Tasks (\(min(animalTasks.count, 10)))") {
                    ForEach(animalTasks.prefix(10)) { task in
                        HStack {
                            Circle()
                                .fill(statusColorForTask(task.status))
                                .frame(width: 8, height: 8)
                            VStack(alignment: .leading) {
                                Text(vm.taskType(for: task)?.name ?? "Task")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                                Text(task.scheduledTime, style: .date)
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                            Spacer()
                            StatusBadgeForTask(status: task.status, accessibility: accessibility)
                        }
                    }
                }

                // Milk history
                if !milkHistory.isEmpty {
                    Section("Recent Milk Records") {
                        ForEach(milkHistory.prefix(10)) { record in
                            HStack {
                                Text(record.session.displayName)
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                                Spacer()
                                Text("\(String(format: "%.1f", record.volumeLitres)) L")
                                    .font(.system(size: 15 * accessibility.fontSizeMultiplier, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                                Text(record.date, style: .date)
                                    .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                                    .foregroundStyle(accessibility.highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                            }
                        }
                    }
                }

                // Delete button in detail view
                Section {
                    Button(role: .destructive) {
                        confirmDeleteAnimal = animal
                        showDeleteConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Label("Delete Animal", systemImage: "trash")
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                                .foregroundColor(Theme.red)
                            Spacer()
                        }
                    }
                    .accessibilityLabel("Delete Animal")
                    .accessibilityHint("Permanently deletes this animal and all associated data")
                } footer: {
                    Text("This will permanently delete \"\(animal.name)\" and ALL associated tasks, milk records, weight records, and supply usage.")
                        .font(.system(size: 12 * accessibility.fontSizeMultiplier, weight: .regular))
                        .foregroundColor(accessibility.highContrastMode ? .white.opacity(0.7) : Theme.secondaryText)
                }
            }
            .background(accessibility.highContrastMode ? Theme.darkGreen : Theme.groupedBackground)
            .scrollContentBackground(accessibility.highContrastMode ? .hidden : .automatic)
            .navigationTitle(animal.name)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Edit") { showEdit = true }
                        Button(role: .destructive) {
                            confirmDeleteAnimal = animal
                            showDeleteConfirmation = true
                        } label: {
                            Label("Delete Animal", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                    }
                    .accessibilityLabel("Animal Options")
                    .accessibilityHint("Edit or delete this animal")
                }
            }
            .sheet(isPresented: $showEdit) { AnimalFormView(animal: animal) }
            .confirmationDialog(
                "Delete \(confirmDeleteAnimal?.name ?? "Animal")?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Animal", role: .destructive) {
                    if let animalToDelete = confirmDeleteAnimal {
                        vm.deleteAnimal(id: animalToDelete.id)
                        dismiss()
                    }
                    confirmDeleteAnimal = nil
                }
                Button("Cancel", role: .cancel) {
                    confirmDeleteAnimal = nil
                }
            } message: {
                if let animalToDelete = confirmDeleteAnimal {
                    Text("This will permanently delete \"\(animalToDelete.name)\" and ALL associated tasks, milk records, weight records, and supply usage. This action cannot be undone.")
                        .font(.system(size: 13 * accessibility.fontSizeMultiplier))
                }
            }
        }
        
        private func statusColorForTask(_ status: TaskStatus) -> Color {
            switch status {
            case .completed: return Theme.green
            case .pending: return Theme.amber
            case .missed: return Theme.red
            case .future: return Theme.secondaryText
            }
        }
    }

    // MARK: - Animal Form (Accessibility Enabled)

    struct AnimalFormView: View {
        @EnvironmentObject var vm: AppViewModel
        @ObservedObject private var accessibility = AccessibilityManager.shared
        @Environment(\.dismiss) private var dismiss

        let animal: Animal?

        @State private var name: String
        @State private var breed: String
        @State private var stage: AnimalStage
        @State private var location: String
        @State private var status: AnimalStatus
        @State private var tagNumber: String
        @State private var dateOfBirth: Date
        @State private var hasDOB: Bool
        @State private var photo: UIImage?
        @State private var showImagePicker = false
        @State private var sourceType: UIImagePickerController.SourceType = .photoLibrary

        init(animal: Animal?) {
            self.animal  = animal
            _name        = State(initialValue: animal?.name        ?? "")
            _breed       = State(initialValue: animal?.breed       ?? "")
            _stage       = State(initialValue: animal?.stage       ?? .production)
            _location    = State(initialValue: animal?.location    ?? "Kagwe")
            _status      = State(initialValue: animal?.status      ?? .healthy)
            _tagNumber   = State(initialValue: animal?.tagNumber   ?? "")
            _dateOfBirth = State(initialValue: animal?.dateOfBirth ?? Date())
            _hasDOB      = State(initialValue: animal?.dateOfBirth != nil)
        }

        private var isValid: Bool {
            !name.trimmingCharacters(in: .whitespaces).isEmpty &&
            !breed.trimmingCharacters(in: .whitespaces).isEmpty
        }

        var body: some View {
            NavigationStack {
                Form {
                    Section("Animal Info") {
                        TextField("Name", text: $name)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        TextField("Breed (e.g. Friesian)", text: $breed)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        TextField("Location", text: $location)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    }

                    Section("Identity") {
                        TextField("Tag Number (optional)", text: $tagNumber)
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .keyboardType(.asciiCapable)
                        Toggle("Date of Birth Known", isOn: $hasDOB.animation())
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        if hasDOB {
                            DatePicker("Date of Birth", selection: $dateOfBirth,
                                       in: ...Date.now, displayedComponents: .date)
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        }
                        if let photo = photo {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 150)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                        }
                        Button("Choose photo from Library") {
                            sourceType = .photoLibrary
                            showImagePicker = true
                        }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                        .accessibilityLabel("Choose Photo")
                        .accessibilityHint("Select a photo from your library")
                    }

                    Section("Classification") {
                        Picker("Stage", selection: $stage) {
                            ForEach(AnimalStage.allCases) { s in
                                Label("\(s.emoji) \(s.displayName)", systemImage: "").tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))

                        Picker("Status", selection: $status) {
                            ForEach(AnimalStatus.allCases, id: \.self) { s in
                                Text(s.displayName).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                    }
                }
                .navigationTitle(animal == nil ? "Add Animal" : "Edit Animal")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                            .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                            .foregroundStyle(accessibility.highContrastMode ? .white : Theme.secondaryText)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(animal == nil ? "Add" : "Save") {
                            save(); dismiss()
                        }
                        .disabled(!isValid)
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(isValid ? (accessibility.highContrastMode ? .white : Theme.green) : (accessibility.highContrastMode ? .white.opacity(0.5) : Theme.secondaryText))
                    }
                }
                .sheet(isPresented: $showImagePicker) {
                    ImagePicker(image: $photo, sourceType: sourceType)
                }
            }
        }

        private func save() {
            let resolvedTag = tagNumber.trimmingCharacters(in: .whitespaces).isEmpty
                ? nil : tagNumber.trimmingCharacters(in: .whitespaces)
            let resolvedDOB       = hasDOB ? dateOfBirth : nil
            let resolvedPhotoData = photo?.jpegData(compressionQuality: 0.8)

            if let existing = animal {
                var updated = existing
                updated.name        = name
                updated.breed       = breed
                updated.stage       = stage
                updated.location    = location
                updated.status      = status
                updated.tagNumber   = resolvedTag
                updated.dateOfBirth = resolvedDOB
                updated.photoData   = resolvedPhotoData
                vm.updateAnimal(updated)
            } else {
                vm.addAnimal(Animal(
                    name: name, breed: breed, stage: stage,
                    location: location, status: status,
                    dateOfBirth: resolvedDOB, tagNumber: resolvedTag,
                    photoData: resolvedPhotoData
                ))
            }
        }
    }

    // MARK: - Weight Trend Chart (Accessibility Enabled)

    struct WeightTrendChart: View {
        let records: [WeightRecord]
        let accessibility: AccessibilityManager

        private var minW: Double { (records.map(\.weightKg).min() ?? 0) * 0.95 }
        private var maxW: Double { (records.map(\.weightKg).max() ?? 1) * 1.05 }

        var body: some View {
            if #available(iOS 17.0, *) {
                Chart(records) { record in
                    LineMark(
                        x: .value("Date", record.date),
                        y: .value("Weight (kg)", record.weightKg)
                    )
                    .foregroundStyle(accessibility.highContrastMode ? Color.white : Theme.green)
                    .lineStyle(StrokeStyle(lineWidth: 2))

                    PointMark(
                        x: .value("Date", record.date),
                        y: .value("Weight (kg)", record.weightKg)
                    )
                    .foregroundStyle(accessibility.highContrastMode ? Color.white : Theme.green)
                    .symbolSize(40)
                }
                .chartYScale(domain: minW...maxW)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    }
                }
                .chartYAxis { AxisMarks(position: .leading) }
                .accessibilityLabel("Weight trend chart")
                .accessibilityValue("Shows weight history over time")
            }
        }
    }

    // MARK: - Image Picker

    struct ImagePicker: UIViewControllerRepresentable {
        @Binding var image: UIImage?
        var sourceType: UIImagePickerController.SourceType

        func makeUIViewController(context: Context) -> UIImagePickerController {
            let picker = UIImagePickerController()
            picker.sourceType = sourceType
            picker.delegate   = context.coordinator
            return picker
        }

        func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

        func makeCoordinator() -> Coordinator { Coordinator(self) }

        class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
            let parent: ImagePicker
            init(_ parent: ImagePicker) { self.parent = parent }

            func imagePickerController(_ picker: UIImagePickerController,
                                       didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
                if let uiImage = info[.originalImage] as? UIImage { parent.image = uiImage }
                picker.dismiss(animated: true)
            }
        }
    }
}

// MARK: - Status Badge For Task (Accessibility Enabled)

struct StatusBadgeForTask: View {
    let status: TaskStatus
    let accessibility: AccessibilityManager
    
    var body: some View {
        Text(label)
            .font(.system(size: 10 * accessibility.fontSizeMultiplier, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, 3)
            .background(foreground.opacity(0.12))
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
}

// MARK: - Animal Filter Sheet (Accessibility Enabled)

struct AnimalFilterSheet: View {
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @Binding var selectedStage: AnimalStage?
    @Binding var selectedStatus: AnimalStatus?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Stage") {
                    Button("All Stages") { selectedStage = nil; dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    ForEach(AnimalStage.allCases) { stage in
                        Button {
                            selectedStage = stage; dismiss()
                        } label: {
                            Label(stage.displayName, systemImage: iconForStage(stage))
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                                .foregroundColor(colorForStage(stage))
                        }
                    }
                }
                Section("Status") {
                    Button("All Statuses") { selectedStatus = nil; dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
                    ForEach(AnimalStatus.allCases, id: \.self) { status in
                        Button {
                            selectedStatus = status; dismiss()
                        } label: {
                            Label(status.displayName, systemImage: iconForStatus(status))
                                .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                                .foregroundColor(colorForStatus(status))
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .font(.system(size: 17 * accessibility.fontSizeMultiplier))
                        .foregroundStyle(accessibility.highContrastMode ? .white : Theme.green)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Filter Sheet Helpers

private func iconForStage(_ stage: AnimalStage) -> String {
    switch stage {
    case .calf:       return "teddybear"
    case .heifer:     return "leaf"
    case .growth:     return "leaf.fill"
    case .breeding:   return "heart"
    case .dryCow:     return "pause.circle"
    case .production: return "drop.fill"
    case .bull:       return "shield.fill"
    }
}

private func colorForStage(_ stage: AnimalStage) -> Color {
    switch stage {
    case .calf:       return Theme.amber
    case .heifer:     return Theme.blue
    case .growth:     return Theme.lightGreen
    case .breeding:   return .pink
    case .dryCow:     return .purple
    case .production: return Theme.green
    case .bull:       return Theme.darkGreen
    }
}

private func iconForStatus(_ status: AnimalStatus) -> String {
    switch status {
    case .healthy:             return "checkmark.circle"
    case .illWithTreatment:    return "cross.case.fill"
    case .illWithoutTreatment: return "cross.case"
    case .culled:              return "trash"
    case .sold:                return "cart"
    }
}

private func colorForStatus(_ status: AnimalStatus) -> Color {
    switch status {
    case .healthy:             return Theme.green
    case .illWithTreatment:    return Theme.amber
    case .illWithoutTreatment: return Theme.red
    case .culled:              return Theme.secondaryText
    case .sold:                return Theme.secondaryText
    }
}

#Preview {
    AnimalsView().environmentObject(AppViewModel())
}

//
//  AnimalsView.swift
//  MifugoCare
//
//  Animal register with detail view and add/edit form
//  Klaxon Digital · March 2026
//

import SwiftUI
import Charts

// MARK: - Animals List
struct AnimalsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var showAddAnimal = false
    @State private var searchText = ""
    @State private var filterStage: AnimalStage? = nil
    @State private var filterStatus: AnimalStatus? = nil
    @State private var showFilter = false
    
    private var filtered: [Animal] {
        vm.animals.filter { a in
            let nameMatch = searchText.isEmpty || a.name.localizedCaseInsensitiveContains(searchText)
            let stageMatch = filterStage == nil || a.stage == filterStage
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
                        HStack(spacing: 8) {
                            if let stage = filterStage {
                                ActiveFilterChip(
                                    title: stage.displayName,
                                    icon: stage.emoji,
                                    color: .blue
                                ) {
                                    filterStage = nil
                                }
                            }
                            if let status = filterStatus {
                                ActiveFilterChip(
                                    title: status.displayName,
                                    icon: "heart.fill", // or a custom icon for status
                                    color: .green
                                ) {
                                    filterStatus = nil
                                }
                            }
                            Button("Clear All") {
                                filterStage = nil
                                filterStatus = nil
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                    }
                    .background(Color(.systemGroupedBackground))
                }
                
                // Main list
                List(filtered) { animal in
                    NavigationLink(destination: AnimalDetailView(animal: animal)) {
                        AnimalRow(animal: animal)
                    }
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
            .navigationTitle("Animals")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddAnimal = true
                    } label: {
                        Label("Add Animal", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showFilter = true
                    } label: {
                        Label(
                            "Filter",
                            systemImage: filterStage != nil || filterStatus != nil
                            ? "line.3.horizontal.decrease.circle.fill"
                            : "line.3.horizontal.decrease.circle"
                        )
                    }
                }
            }
            .sheet(isPresented: $showAddAnimal) {
                AnimalFormView(animal: nil)
            }
            .sheet(isPresented: $showFilter) {
                AnimalFilterSheet(
                    selectedStage: $filterStage,
                    selectedStatus: $filterStatus
                )
            }

        }
        
    }
    
    
    // MARK: - Animal Row
    
    // MARK: - Animal Row
    
    struct AnimalRow: View {
        let animal: Animal
        
        var body: some View {
            HStack(spacing: 14) {
                if let data = animal.photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.secondary.opacity(0.3), lineWidth: 1))
                } else {
                    ZStack {
                        Circle()
                            .fill(MifugoTheme.stageColor(animal.stage).opacity(0.15))
                            .frame(width: 44, height: 44)
                        Text(animal.stage.emoji)
                            .font(.title3)
                    }
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(animal.name)
                            .font(.system(size: 18, weight: .semibold))
                        StageBadge(stage: animal.stage)
                        if animal.status != .healthy {
                            Text(animal.status.displayName)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(MifugoTheme.statusColor(animal.status))
                                .cornerRadius(8)
                        }
                    }
                    Text(animal.breed)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Label(animal.location, systemImage: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let tag = animal.tagNumber {
                        Text("Tag: \(tag)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
    
    struct StageBadge: View {
        let stage: AnimalStage
        var body: some View {
            Text(stage.displayName)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(MifugoTheme.stageColor(stage))
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(MifugoTheme.stageColor(stage).opacity(0.12))
                .cornerRadius(8)
        }
    }
    
    // MARK: - Animal Detail
    
    // MARK: - Animal Detail
    
    struct AnimalDetailView: View {
        @EnvironmentObject var vm: AppViewModel
        let animal: Animal
        @State private var showEdit = false
        
        private var animalTasks: [CareTask] {
            vm.tasks.filter { $0.animalId == animal.id }.sorted { $0.scheduledTime > $1.scheduledTime }
        }
        private var milkHistory: [MilkRecord] {
            vm.milkRecords.filter { $0.animalId == animal.id }.sorted { $0.date > $1.date }
        }
        private var weightHistory: [WeightRecord] {
            vm.weightHistory(for: animal.id)
        }
        private var totalMilk: Double {
            milkHistory.reduce(0) { $0 + $1.volumeLitres }
        }
        
        var body: some View {
            List {
                // Header card
                Section {
                    VStack(spacing: 12) {
                        if let data = animal.photoData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()   // 🆕 Fill the frame
                                .frame(height: 250)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)) // 🆕 Rounded square
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                                )
                        } else {
                            ZStack {
                                Circle()
                                    .fill(MifugoTheme.stageColor(animal.stage).opacity(0.15))
                                    .frame(width: 100, height: 100)
                                Text(animal.stage.emoji)
                                    .font(.system(size: 48))
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 6) {
                           // Text(animal.name).font(.title2.bold())
                            Text(animal.breed).foregroundStyle(.secondary)
                            StageBadge(stage: animal.stage)
                        }
                    }
                    .padding(.vertical, 8)
                    
                    LabeledContent("Location", value: animal.location)
                    LabeledContent("Status", value: animal.status.displayName)
                    LabeledContent("Tag Number", value: animal.tagNumber ?? "—")
                    if let dob = animal.dateOfBirth {
                        LabeledContent("Date of Birth", value: dob, format: .dateTime.day().month().year())
                    }
                    LabeledContent("Added", value: animal.createdAt, format: .dateTime.day().month().year())
                }
                
                // Stats
                Section("Statistics") {
                    LabeledContent("Total Tasks", value: "\(animalTasks.count)")
                    LabeledContent("Completed", value: "\(animalTasks.filter { $0.status == .completed }.count)")
                    LabeledContent("Total Milk", value: "\(String(format: "%.1f", totalMilk)) L")
                    if let latest = weightHistory.last {
                        LabeledContent("Current Weight", value: "\(String(format: "%.1f", latest.weightKg)) kg")
                    }
                    if let gain = vm.weightGain(for: animal.id) {
                        let sign = gain >= 0 ? "+" : ""
                        LabeledContent("Weight Change", value: "\(sign)\(String(format: "%.1f", gain)) kg")
                    }
                }
                
                // Weight history
                if !weightHistory.isEmpty {
                    Section {
                        WeightTrendChart(records: weightHistory)
                            .frame(height: 140)
                            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                        
                        ForEach(weightHistory.reversed().prefix(8)) { record in
                            HStack {
                                Image(systemName: "scalemass.fill")
                                    .foregroundStyle(MifugoTheme.green)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(String(format: "%.1f", record.weightKg)) kg")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(record.date, style: .date)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if let idx = weightHistory.firstIndex(where: { $0.id == record.id }), idx > 0 {
                                    let prev = weightHistory[idx - 1].weightKg
                                    let diff = record.weightKg - prev
                                    let sign = diff >= 0 ? "+" : ""
                                    Text("\(sign)\(String(format: "%.1f", diff)) kg")
                                        .font(.caption.bold())
                                        .foregroundStyle(diff >= 0 ? MifugoTheme.green : MifugoTheme.amber)
                                }
                            }
                        }
                    } header: {
                        Text("Weight History (\(weightHistory.count))")
                    }
                }
                
                // Task history
                Section("Recent Tasks (\(min(animalTasks.count, 10)))") {
                    ForEach(animalTasks.prefix(10)) { task in
                        HStack {
                            Circle()
                                .fill(MifugoTheme.statusColor(task.status))
                                .frame(width: 8, height: 8)
                            VStack(alignment: .leading) {
                                Text(vm.taskType(for: task)?.name ?? "Task")
                                    .font(.subheadline)
                                Text(task.scheduledTime, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            StatusBadge(status: task.status)
                        }
                    }
                }
                
                // Milk history
                if !milkHistory.isEmpty {
                    Section("Recent Milk Records") {
                        ForEach(milkHistory.prefix(10)) { record in
                            HStack {
                                Text(record.session.displayName)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(String(format: "%.1f", record.volumeLitres)) L")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(MifugoTheme.green)
                                Text(record.date, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(animal.name)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Edit") { showEdit = true }
                }
            }
            .sheet(isPresented: $showEdit) {
                AnimalFormView(animal: animal)
            }
        }
    }
    
    // MARK: - Animal Form
    
    struct AnimalFormView: View {
        @EnvironmentObject var vm: AppViewModel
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
        @State private var photo: UIImage?          // 🆕 Added
        @State private var showImagePicker = false  // 🆕 Added
        @State private var sourceType: UIImagePickerController.SourceType = .photoLibrary
        
        init(animal: Animal?) {
            self.animal = animal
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
                        TextField("Breed (e.g. Friesian)", text: $breed)
                        TextField("Location", text: $location)
                    }
                    
                    Section("Identity") {
                        TextField("Tag Number (optional)", text: $tagNumber)
                            .keyboardType(.asciiCapable)
                        
                        Toggle("Date of Birth Known", isOn: $hasDOB.animation())
                        if hasDOB {
                            DatePicker(
                                "Date of Birth",
                                selection: $dateOfBirth,
                                in: ...Date.now,
                                displayedComponents: .date
                            )
                        }
                        
                        if let photo = photo {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 150)
                                .cornerRadius(8)
                        }
                        
                        HStack {
                            
                            Button("Choose photo from Library") {
                                sourceType = .photoLibrary
                                showImagePicker = true
                            }
                        }
                    }
                    
                    Section("Classification") {
                        Picker("Stage", selection: $stage) {
                            ForEach(AnimalStage.allCases) { s in
                                Label("\(s.emoji) \(s.displayName)", systemImage: "").tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        
                        Picker("Status", selection: $status) {
                            ForEach(AnimalStatus.allCases, id: \.self) { s in
                                Text(s.displayName).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    
                }
                .navigationTitle(animal == nil ? "Add Animal" : "Edit Animal")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(animal == nil ? "Add" : "Save") {
                            save()
                            dismiss()
                        }
                        .disabled(!isValid) }
                }
                .sheet(isPresented: $showImagePicker) {
                    ImagePicker(image: $photo, sourceType: sourceType)
                }
            }
        }
        
        private func save() {
            let resolvedTag = tagNumber.trimmingCharacters(in: .whitespaces).isEmpty
            ? nil
            : tagNumber.trimmingCharacters(in: .whitespaces)
            let resolvedDOB = hasDOB ? dateOfBirth : nil
            
            // Convert UIImage to Data (JPEG with compression)
            var resolvedPhotoData: Data? = nil
            if let photo = photo {
                resolvedPhotoData = photo.jpegData(compressionQuality: 0.8)
            }
            
            if let existing = animal {
                var updated = existing
                updated.name        = name
                updated.breed       = breed
                updated.stage       = stage
                updated.location    = location
                updated.status      = status
                updated.tagNumber   = resolvedTag
                updated.dateOfBirth = resolvedDOB
                updated.photoData   = resolvedPhotoData   // 🆕 Save photo data
                vm.updateAnimal(updated)
            } else {
                let new = Animal(
                    name: name,
                    breed: breed,
                    stage: stage,
                    location: location,
                    status: status,
                    dateOfBirth: resolvedDOB,
                    tagNumber: resolvedTag,
                    photoData: resolvedPhotoData          // 🆕 Save photo data
                )
                vm.addAnimal(new)
            }
        }
        
    }
    
    // MARK: - Weight Trend Chart
    
    struct WeightTrendChart: View {
        let records: [WeightRecord]   // expected oldest → newest
        
        private var minW: Double { (records.map(\.weightKg).min() ?? 0) * 0.95 }
        private var maxW: Double { (records.map(\.weightKg).max() ?? 1) * 1.05 }
        
        var body: some View {
            if #available(iOS 17.0, *) {
                Chart(records) { record in
                    LineMark(
                        x: .value("Date", record.date),
                        y: .value("Weight (kg)", record.weightKg)
                    )
                    .foregroundStyle((Color("MifugoGreen")))
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    
                    PointMark(
                        x: .value("Date", record.date),
                        y: .value("Weight (kg)", record.weightKg)
                    )
                    .foregroundStyle((Color("MifugoGreen")))
                    .symbolSize(40)
                }
                .chartYScale(domain: minW...maxW)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
            }
        }
    }
    
  
    struct ImagePicker: UIViewControllerRepresentable {
        @Binding var image: UIImage?
        var sourceType: UIImagePickerController.SourceType
        
        func makeUIViewController(context: Context) -> UIImagePickerController {
            let picker = UIImagePickerController()
            picker.sourceType = sourceType
            picker.delegate = context.coordinator
            return picker
        }
        
        func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
        
        func makeCoordinator() -> Coordinator {
            Coordinator(self)
        }
        
        class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
            let parent: ImagePicker
            init(_ parent: ImagePicker) { self.parent = parent }
            
            func imagePickerController(_ picker: UIImagePickerController,
                                       didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
                if let uiImage = info[.originalImage] as? UIImage {
                    parent.image = uiImage
                }
                picker.dismiss(animated: true)
            }
        }
    }
}

struct AnimalFilterSheet: View {
    @Binding var selectedStage: AnimalStage?
    @Binding var selectedStatus: AnimalStatus?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Stage") {
                    Button("All Stages") {
                        selectedStage = nil
                        dismiss()
                    }
                    ForEach(AnimalStage.allCases) { stage in
                        Button {
                            selectedStage = stage
                            dismiss()
                        } label: {
                            Label(stage.displayName, systemImage: iconForStage(stage))
                                .foregroundColor(colorForStage(stage))
                        }
                    }
                }

                Section("Status") {
                    Button("All Statuses") {
                        selectedStatus = nil
                        dismiss()
                    }
                    ForEach(AnimalStatus.allCases, id: \.self) { status in
                        Button {
                            selectedStatus = status
                            dismiss()
                        } label: {
                            Label(status.displayName, systemImage: iconForStatus(status))
                                .foregroundColor(colorForStatus(status))
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
private func iconForStage(_ stage: AnimalStage) -> String {
    switch stage {
    case .calf:       return "teddybear"
    case .heifer:     return "cow"
    case .growth:     return "leaf"
    case .breeding:   return "heart"
    case .dryCow:     return "pause.circle"
    case .production: return "drop.fill"
    case .bull: return "bull"
    }
}

private func colorForStage(_ stage: AnimalStage) -> Color {
    switch stage {
    case .calf:       return .orange
    case .heifer:     return .blue
    case .growth:     return .green
    case .breeding:   return .pink
    case .dryCow:     return .purple
    case .production: return Color("MifugoGreen")
    case .bull: return Color("MifugoDarkGreen")
    }
}

private func iconForStatus(_ status: AnimalStatus) -> String {
    switch status {
    case .healthy: return "checkmark.circle"
    case .illWithTreatment: return "cross.case.fill"
    case .illWithoutTreatment: return "cross.case"
    case .culled: return "trash"
    case .sold: return "cart"
    }
}

private func colorForStatus(_ status: AnimalStatus) -> Color {
    switch status {
    case .healthy: return Color("MifugoGreen")
    case .illWithTreatment: return Color("MifugoLightGreen")
    case .illWithoutTreatment: return .yellow
    case .culled: return Color("MifugoRed")
    case .sold: return .gray
    }
}
#Preview {
    AnimalsView().environmentObject(AppViewModel())
}

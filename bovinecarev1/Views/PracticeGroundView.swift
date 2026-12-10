// MifugoCare — PracticeGroundView.swift
// The mandatory demo: a mid-journey farm where the farmer completes the four
// practices, watches supplies move and earns badges.
// Klaxon Digital · December 2026

import SwiftUI
import PhotosUI

struct PracticeGroundView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject var coordinator = OnboardingCoordinator.shared
    @ObservedObject private var rewards = RewardsStore.shared

    @State private var activePractice: PracticeID?
    @State private var badgeToast: BadgeID?
    @State private var restockSupply: Supply?

    private var species: FarmerSpecies { coordinator.selections.species ?? .cattle }
    private var activity: FarmerActivity { coordinator.selections.activity ?? .dairy }
    private var cycle: (current: Int, total: Int) { species.demoCycle(for: activity) }
    private var completed: [PracticeID] { coordinator.selections.completedPractices }
    private var allDone: Bool { completed.count >= PracticeID.allCases.count }

    private var percent: Int {
        if let last = PracticeID.allCases.last(where: { completed.contains($0) }) {
            return last.progressPercent
        }
        return 10
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                ForEach(PracticeID.allCases) { practice in
                    practiceCard(practice)
                }

                if allDone {
                    Button {
                        coordinator.continueToLoop()
                    } label: {
                        Text("Continue to the loop").frame(maxWidth: .infinity)
                    }
                    .accessibleButton()

                    if !coordinator.isCommercialFallback {
                        Button {
                            coordinator.chooseStartFarm()
                        } label: {
                            Text("Start my own farm")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .foregroundStyle(Theme.green)
                    }
                }

                suppliesSection

                if coordinator.isCommercialFallback {
                    Link(destination: URL(string: "mailto:hello@klaxondigital.co.ke?subject=MifugoCare%20commercial%20farm")!) {
                        Label("Contact us about your commercial farm", systemImage: "envelope.fill")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Theme.green)
                    }
                }

                Label("Sample farm. Nothing here is saved to a real farm.", systemImage: "info.circle")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
        }
        .background(Theme.groupedBackground)
        .sheet(item: $activePractice) { practice in
            PracticeSheet(practice: practice) { finished in
                if let award = coordinator.completePractice(finished) {
                    badgeToast = award.badge
                }
                DemoSnapshot.save(from: vm)
            }
            .environmentObject(vm)
            .environmentObject(coordinator)
        }
        .sheet(item: $restockSupply) { supply in
            QuickRestockSheet(supply: supply) { quantity, cost in
                vm.restockSupply(id: supply.id, quantity: quantity, unitCostAtRestock: cost)
                DemoSnapshot.save(from: vm)
            }
            .environmentObject(vm)
        }
        .overlay(alignment: .bottom) {
            if let badge = badgeToast {
                BadgeEarnedCard(badge: badge)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onTapGesture { badgeToast = nil }
                    .task(id: badge) {
                        try? await Task.sleep(nanoseconds: 3_000_000_000)
                        badgeToast = nil
                    }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: badgeToast)
        .onAppear {
            if coordinator.isCommercialFallback == false {
                DemoScenarioSeeder.seedIfNeeded(coordinator.selections)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("DEMO", systemImage: "eye.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.amber)
                    .clipShape(Capsule())

                Spacer()

                Text("\(species.emoji) \(species.displayName) · \(activity.displayName)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.secondaryText)
            }

            Text("Practice ground")
                .font(.system(size: 27, weight: .bold))
                .foregroundStyle(Theme.primaryText)

            Text("Day \(cycle.current) of \(cycle.total) · this farm was already running when you arrived.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondaryText)

            OnboardingProgressBar(percent: percent)
                .padding(.top, 2)

            HStack(spacing: 8) {
                Text("\(species.emoji) \(vm.animals.first?.name ?? "Your animal")")
                    .font(.system(size: 13, weight: .semibold))
                Text("·")
                    .foregroundStyle(Theme.secondaryText)
                Text(animalCountLabel)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Text("Sifa \(rewards.balance)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.amber)
            }
            .padding(12)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))

            let earned = PracticeID.allCases.filter { completed.contains($0) }
            if !earned.isEmpty {
                HStack(spacing: 6) {
                    ForEach(earned) { practice in
                        Image(systemName: practice.badge.icon)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.green)
                            .accessibilityLabel(practice.badge.swahiliName)
                    }
                    Text("\(earned.count) of 4 badges")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                }
            }
        }
    }

    private var animalCountLabel: String {
        if species == .chicken, let band = coordinator.selections.band {
            return "\(vm.animals.count) sampled from \(band.seedCount(for: species)) birds"
        }
        return "\(vm.animals.count) animal\(vm.animals.count == 1 ? "" : "s")"
    }

    // MARK: - Practice cards

    private func practiceCard(_ practice: PracticeID) -> some View {
        let done = completed.contains(practice)
        return Button {
            guard !done else { return }
            activePractice = practice
        } label: {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(done ? Theme.green : Theme.green.opacity(0.12))
                        .frame(width: 38, height: 38)
                    Image(systemName: done ? "checkmark" : practice.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(done ? .white : Theme.green)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(practice.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.primaryText)
                    Text(practice.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.leading)
                    if done {
                        Text("Earned \(practice.badge.swahiliName)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.green)
                    }
                }

                Spacer()

                Text(done ? "Done" : "Start")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(done ? Theme.secondaryText : Theme.green)
            }
            .padding(14)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(done ? Theme.green.opacity(0.25) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(practice.title). \(done ? "Completed" : "Start practice")")
    }

    // MARK: - Supplies

    private var suppliesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Supplies")
                .font(.system(size: 16, weight: .semibold))
                .padding(.top, 6)

            ForEach(vm.supplies) { supply in
                supplyRow(supply)
            }

            if vm.lowStockSupplies.isEmpty == false {
                Label("A supply crossed its reorder level. Restock to keep the ledger honest.", systemImage: "cart.badge.minus")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.amber)
            }
        }
    }

    private func supplyRow(_ supply: Supply) -> some View {
        let low = supply.isLowStock
        let color: Color = supply.currentStock <= supply.reorderLevel / 2 ? Theme.red : (low ? Theme.amber : Theme.green)
        return HStack(spacing: 10) {
            Image(systemName: supply.category == .feed ? "bag.fill" : (supply.category == .medicine ? "cross.vial.fill" : "leaf.fill"))
                .foregroundStyle(color)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(supply.name)
                    .font(.system(size: 13, weight: .medium))
                Text("\(supply.currentStock.formatted()) \(supply.unitOfMeasure.displayName) · reorder at \(supply.reorderLevel.formatted())")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.secondaryText)
            }

            Spacer()

            if low {
                Button("Restock") { restockSupply = supply }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.green)
            }
        }
        .padding(10)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
}

// MARK: - Practice sheet switch

struct PracticeSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var coordinator: OnboardingCoordinator
    let practice: PracticeID
    let onComplete: (PracticeID) -> Void

    var body: some View {
        NavigationStack {
            Group {
                switch practice {
                case .feeding:
                    FeedingPracticeView(practice: practice, onComplete: onComplete)
                case .baseline:
                    BaselinePracticeView(practice: practice, onComplete: onComplete)
                case .welfare:
                    WelfarePracticeView(practice: practice, onComplete: onComplete)
                case .vaccination:
                    VaccinationPracticeView(practice: practice, onComplete: onComplete)
                }
            }
            .navigationTitle(practice.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Feeding

struct FeedingPracticeView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let practice: PracticeID
    let onComplete: (PracticeID) -> Void

    @State private var quantity: Double = 3
    @State private var message: String?

    private var task: CareTask? {
        vm.tasks.first { vm.taskType(for: $0)?.category == .feeding && $0.status != .completed }
    }
    private var animal: Animal? {
        guard let id = task?.animalId else { return vm.animals.first }
        return vm.animals.first { $0.id == id }
    }
    private var supply: Supply? {
        guard let sid = task.flatMap({ vm.taskType(for: $0)?.defaultSupplyId }) else { return nil }
        return vm.supply(id: sid)
    }

    var body: some View {
        Form {
            Section("The existing task") {
                if let task, let type = vm.taskType(for: task) {
                    LabeledContent("Task", value: type.name)
                    LabeledContent("Animal", value: animal?.name ?? "—")
                    Text(type.instructions ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                } else {
                    Text("No feeding task found in this demo.")
                        .foregroundStyle(Theme.amber)
                }
            }

            Section("Adjust the feed") {
                Stepper(value: $quantity, in: 0.5...20, step: 0.5) {
                    Text("\(quantity.formatted()) kg")
                        .font(.system(size: 16, weight: .semibold))
                }
                if let supply {
                    LabeledContent("In stock", value: "\(supply.currentStock.formatted()) \(supply.unitOfMeasure.displayName)")
                    Text("Saving will deduct \(quantity.formatted()) \(supply.unitOfMeasure.displayName) from \(supply.name).")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }

            if let message {
                Section { Text(message).foregroundStyle(Theme.red) }
            }

            Section {
                Text("This is Practice 1 · Hatua ya Kwanza comes next.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            MainActionBar {
                MainActionButton(
                    title: "Feed \(animal?.name ?? "the animal")",
                    isEnabled: task != nil,
                    action: save
                )
            }
        }
        .onAppear {
            if let qty = task.flatMap({ vm.taskType(for: $0)?.defaultSupplyQty }) {
                quantity = qty
            }
        }
    }

    private func save() {
        guard let task else { return }
        switch vm.completeTask(task, supplyQty: quantity) {
        case .success:
            onComplete(practice)
            dismiss()
        case .failure(let error):
            message = error.localizedDescription
        }
    }
}

// MARK: - Baseline

struct BaselinePracticeView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var coordinator: OnboardingCoordinator
    @Environment(\.dismiss) private var dismiss
    let practice: PracticeID
    let onComplete: (PracticeID) -> Void

    @State private var weightText = ""
    @State private var bcs: Double = 3.0
    @State private var photoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var message: String?

    private var task: CareTask? {
        vm.tasks.first { vm.taskType(for: $0)?.category == .weighing && $0.status == .pending }
    }
    private var animal: Animal? {
        guard let id = task?.animalId else { return vm.animals.first }
        return vm.animals.first { $0.id == id }
    }

    var body: some View {
        Form {
            Section("The existing task") {
                if let task, let type = vm.taskType(for: task) {
                    LabeledContent("Task", value: type.name)
                    LabeledContent("Animal", value: animal?.name ?? "—")
                } else {
                    Text("No Fast Check task found in this demo.")
                        .foregroundStyle(Theme.amber)
                }
            }

            Section("Your baseline") {
                TextField("Weight in kg", text: $weightText)
                    .keyboardType(.decimalPad)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Body condition")
                        Spacer()
                        Text(String(format: "%.2f / 5", bcs))
                            .foregroundStyle(Theme.secondaryText)
                    }
                    Slider(value: $bcs, in: 1...5, step: 0.25)
                        .tint(Theme.green)
                }
            }

            Section("Photo (optional)") {
                switch coordinator.selections.photoConsent {
                case .notAsked:
                    Text("A photo helps track body condition over time. It stays on this phone.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    HStack {
                        Button("Allow photos") { coordinator.setPhotoConsent(.granted) }
                            .foregroundStyle(Theme.green)
                        Spacer()
                        Button("Not now") { coordinator.setPhotoConsent(.declined) }
                            .foregroundStyle(.secondary)
                    }
                case .granted:
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label(photoData == nil ? "Choose a photo" : "Photo added", systemImage: "camera.fill")
                            .foregroundStyle(Theme.green)
                    }
                    Text("Device only. You can turn this off later.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                case .declined:
                    Text("No photo. The baseline still saves.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Button("Allow photos after all") { coordinator.setPhotoConsent(.granted) }
                        .foregroundStyle(Theme.green)
                }
            }

            if let message {
                Section { Text(message).foregroundStyle(Theme.red) }
            }

            Section {
                Text("Practice 2 · Kipimo Sahihi and 1 Sifa Token.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            MainActionBar {
                MainActionButton(
                    title: "Save baseline",
                    isEnabled: task != nil && Double(weightText) != nil,
                    action: save
                )
            }
        }
        .onChange(of: photoItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    photoData = data
                }
            }
        }
        .onAppear {
            if weightText.isEmpty, let stored = vm.latestWeight(for: animal?.id ?? "") {
                weightText = String(format: "%.1f", stored.weightKg)
            }
        }
    }

    private func save() {
        guard let task, let weight = Double(weightText) else {
            message = "Enter a valid weight."
            return
        }
        let notes = String(format: "BCS %.2f", bcs)
        switch vm.completeTask(task, weightKg: weight, notes: notes) {
        case .success:
            if let animal, let photoData {
                var updated = animal
                updated.photoData = photoData
                vm.updateAnimal(updated)
            }
            onComplete(practice)
            dismiss()
        case .failure(let error):
            message = error.localizedDescription
        }
    }
}

// MARK: - Welfare

struct WelfarePracticeView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let practice: PracticeID
    let onComplete: (PracticeID) -> Void

    @State private var notes = ""
    @State private var message: String?

    private var task: CareTask? {
        vm.tasks.first { vm.taskType(for: $0)?.category == .welfare }
    }
    private var animal: Animal? {
        guard let id = task?.animalId else { return vm.animals.first }
        return vm.animals.first { $0.id == id }
    }

    var body: some View {
        Form {
            Section("Welfare check") {
                if let task, let type = vm.taskType(for: task) {
                    LabeledContent("Task", value: type.name)
                    LabeledContent("Animal", value: animal?.name ?? "—")
                    Text(type.instructions ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                } else {
                    Text("No welfare task found in this demo.")
                        .foregroundStyle(Theme.amber)
                }
            }

            Section("What did you see?") {
                TextField("Notes (e.g. score 2, slight favour on left hoof)", text: $notes, axis: .vertical)
                    .lineLimit(3...5)
            }

            if let message {
                Section { Text(message).foregroundStyle(Theme.red) }
            }

            Section {
                Text("Practice 3 · Mkulima Makini. A vet or buyer would ask for this.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            MainActionBar {
                MainActionButton(
                    title: "Save welfare record",
                    isEnabled: task != nil,
                    action: save
                )
            }
        }
    }

    private func save() {
        guard let task else { return }
        switch vm.completeTask(task, notes: notes.isEmpty ? nil : notes) {
        case .success:
            onComplete(practice)
            dismiss()
        case .failure(let error):
            message = error.localizedDescription
        }
    }
}

// MARK: - Vaccination

struct VaccinationPracticeView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let practice: PracticeID
    let onComplete: (PracticeID) -> Void

    @State private var message: String?

    private var task: CareTask? {
        vm.tasks.first { vm.taskType(for: $0)?.category == .vaccination }
    }
    private var animal: Animal? {
        guard let id = task?.animalId else { return vm.animals.first }
        return vm.animals.first { $0.id == id }
    }
    private var vaccine: Supply? {
        guard let sid = task.flatMap({ vm.taskType(for: $0)?.defaultSupplyId }) else { return nil }
        return vm.supply(id: sid)
    }

    var body: some View {
        Form {
            Section("Next vaccination") {
                if let task, let type = vm.taskType(for: task) {
                    LabeledContent("Vaccine", value: type.name)
                    LabeledContent("Animal", value: animal?.name ?? "—")
                    LabeledContent("Due", value: task.scheduledTime.formatted(date: .abbreviated, time: .omitted))
                    if let vaccine {
                        LabeledContent("Dose from stock", value: "\(vaccine.name)")
                        LabeledContent("In stock", value: "\(vaccine.currentStock.formatted()) doses")
                    }
                } else {
                    Text("No vaccination task found in this demo.")
                        .foregroundStyle(Theme.amber)
                }
            }

            if let message {
                Section { Text(message).foregroundStyle(Theme.red) }
            }

            Section {
                Text("Practice 4 · Mlezi. The health calendar stays live.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            MainActionBar {
                MainActionButton(
                    title: "Confirm vaccination",
                    isEnabled: task != nil,
                    action: save
                )
            }
        }
    }

    private func save() {
        guard let task else { return }
        switch vm.completeTask(task, notes: "Confirmed in practice ground") {
        case .success:
            onComplete(practice)
            dismiss()
        case .failure(let error):
            message = error.localizedDescription
        }
    }
}

// MARK: - Quick restock

struct QuickRestockSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let supply: Supply
    let onRestock: (Double, Double) -> Void

    @State private var quantity = "20"
    @State private var unitCost: String = ""

    private var restockQty: Double? {
        Double(quantity).flatMap { $0 > 0 ? $0 : nil }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(supply.name) {
                    LabeledContent("Current stock", value: "\(supply.currentStock.formatted()) \(supply.unitOfMeasure.displayName)")
                    LabeledContent("Reorder level", value: supply.reorderLevel.formatted())
                    TextField("Quantity to add", text: $quantity)
                        .keyboardType(.decimalPad)
                    TextField("Unit cost", text: $unitCost)
                        .keyboardType(.decimalPad)
                }

                Section {
                    Text("The stock level and ledger update immediately.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .safeAreaInset(edge: .bottom) {
                MainActionBar {
                    MainActionButton(
                        title: "Record restock",
                        isEnabled: restockQty != nil,
                        action: record
                    )
                }
            }
            .navigationTitle("Restock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                if unitCost.isEmpty { unitCost = String(format: "%.0f", supply.unitCost) }
            }
        }
    }

    private func record() {
        guard let qty = restockQty else { return }
        onRestock(qty, Double(unitCost) ?? supply.unitCost)
        dismiss()
    }
}

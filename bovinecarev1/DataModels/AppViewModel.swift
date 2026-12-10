// MifugoCare — AppViewModel.swift
// MVVM ViewModel — ObservableObject with @Published state
// Klaxon Digital · March 2026
// Updated: November 2026 — demo mode + farm scoping
//

import Foundation
import Combine
import SwiftUI

typealias TaskCompletionError = AppViewModel.TaskCompletionError

@MainActor
final class AppViewModel: ObservableObject {

    private let store = DataStore.shared

    // MARK: - Auth State

    @Published var isAuthenticated: Bool = false
    @Published var userName: String = ""
    @Published var userEmail: String = ""
    @Published var authMethod: String = ""
    @Published var alerts: [MifugoAlert] = []
    @Published var notifPrefs: NotificationPreferences = NotificationPreferences()


    // MARK: - Data State

    @Published var animals:       [Animal]         = []
    @Published var taskTypes:     [TaskType]       = []
    @Published var tasks:         [CareTask]       = []
    @Published var milkRecords:   [MilkRecord]     = []
    @Published var supplies:      [Supply]         = []
    @Published var supplyUsage:   [SupplyUsage]    = []
    @Published var supplyRestocks:[SupplyRestock]  = []
    @Published var weightRecords: [WeightRecord]   = []

    // MARK: - UI State

    @Published var selectedDate: Date = Date()
    @Published var selectedTab: Tab = .home

    enum Tab: Int {
        case home, tasks, supplies, reports, profile
    }

    // MARK: - Timer

    private var tickTimer: AnyCancellable?

    // MARK: - Init

    init() {
        // No auto-seed. Restore mode and active farm, then load.
        store.restoreActiveFarm()
        Task { @MainActor in
            self.reload()
            self.startTickTimer()
            self.setupSyncObserver()
        }
    }

    private func setupSyncObserver() {
        NotificationCenter.default.addObserver(
            forName: .dataStoreDidSync, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reload()
            }
        }
    }

    // MARK: - Tick Timer

    private func startTickTimer() {
        tickTimer = Timer.publish(every: 60, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.promoteFutureTasks()
                }
            }
    }

    // MARK: - Promote Future → Pending

    private func promoteFutureTasks() {
        guard !isDemoMode else { return }   // no task mutation in demo
        let now = Date()
        var changed = false
        for i in tasks.indices {
            if tasks[i].status == .future && tasks[i].scheduledTime <= now {
                tasks[i].status = .pending
                tasks[i].modifiedAt = Date()
                store.upsertTask(tasks[i])
                changed = true
            }
        }
        if changed { tasks = tasks }
    }

    // MARK: - Reload (mode-aware)

    func reload() {
        if isDemoMode {
            let demo = DemoDataStore.shared
            animals        = demo.loadAnimals()
            taskTypes      = demo.loadTaskTypes()
            tasks          = demo.loadTasks()
            milkRecords    = demo.loadMilkRecords()
            supplies       = demo.loadSupplies()
            supplyUsage    = demo.loadSupplyUsage()
            supplyRestocks = demo.loadSupplyRestocks()
            weightRecords  = demo.loadWeightRecords()
            alerts = []
            return
        }

        animals        = store.loadAnimals()
        taskTypes      = store.loadTaskTypes()
        tasks          = store.loadTasks()
        milkRecords    = store.loadMilkRecords()
        supplies       = store.loadSupplies()
        supplyUsage    = store.loadSupplyUsage()
        supplyRestocks = store.loadSupplyRestocks()
        weightRecords  = store.loadWeightRecords()
        promoteFutureTasks()
        markMissedTasks(graceMinutes: 120)
        generateAlerts()
    }
    // MARK: - Task Status Logic

    func effectiveStatus(for task: CareTask) -> TaskStatus {
        switch task.status {
        case .completed:
            return .completed
        case .missed:
            return .missed
        case .pending:
            if task.scheduledTime > Date() { return .future }
            return .pending
        case .future:
            if task.scheduledTime <= Date() { return .pending }
            return .future
        }
    }

    // MARK: - Tasks for selected date

    var tasksForSelectedDate: [CareTask] {
        let cal = Calendar.current
        return tasks
            .filter { cal.isDate($0.scheduledTime, inSameDayAs: selectedDate) }
            .sorted { $0.scheduledTime < $1.scheduledTime }
    }

    func tasks(for date: Date) -> [CareTask] {
        let cal = Calendar.current
        return tasks
            .filter { cal.isDate($0.scheduledTime, inSameDayAs: date) }
            .sorted { $0.scheduledTime < $1.scheduledTime }
    }

    // MARK: - Task Completion Error

    enum TaskCompletionError: LocalizedError {
        case supplyMissing(supplyId: String)
        case insufficientStock(needed: Double, available: Double)
        case missingMilkVolume
        case missingWeight
        case missingSupplyQuantity

        var errorDescription: String? {
            switch self {
            case .supplyMissing:
                return "The linked supply no longer exists. Edit the task type to remove or replace it, then try again."
            case .insufficientStock(let needed, let available):
                return String(format: "Not enough stock. Needs %.1f but only %.1f available. Restock first.", needed, available)
            case .missingMilkVolume:
                return "Enter the milk volume before completing this task."
            case .missingWeight:
                return "Enter the weight before completing this task."
            case .missingSupplyQuantity:
                return "Enter the quantity used before completing this task."
            }
        }
    }

    // MARK: - Complete Task

    @discardableResult
    func completeTask(
        _ task: CareTask,
        milkVolume: Double? = nil,
        weightKg: Double? = nil,
        supplyId: String? = nil,
        supplyQty: Double? = nil,
        notes: String? = nil
    ) -> Result<Void, TaskCompletionError> {
        let category          = taskType(for: task)?.category
        let resolvedSupplyId  = supplyId  ?? taskType(for: task)?.defaultSupplyId
        let resolvedSupplyQty = supplyQty ?? taskType(for: task)?.defaultSupplyQty

        if category == .milking, (milkVolume ?? 0) <= 0 {
            return .failure(.missingMilkVolume)
        }
        if category == .weighing, (weightKg ?? 0) <= 0 {
            return .failure(.missingWeight)
        }

        if let sid = resolvedSupplyId {
            guard let qty = resolvedSupplyQty, qty > 0 else {
                return .failure(.missingSupplyQuantity)
            }
            guard let supply = supply(id: sid) else {
                return .failure(.supplyMissing(supplyId: sid))
            }
            guard supply.currentStock >= qty else {
                return .failure(.insufficientStock(needed: qty, available: supply.currentStock))
            }
            deductSupply(id: sid, qty: qty, taskId: task.id)
        }

        if let vol = milkVolume, vol > 0 {
            let record = MilkRecord(
                farmId: task.farmId,
                animalId: task.animalId,
                date: Date(),
                volumeLitres: vol,
                session: Calendar.current.component(.hour, from: Date()) < 12 ? .morning : .evening
            )
            if isDemoMode {
                milkRecords.append(record)
            } else {
                store.addMilkRecord(record)
                milkRecords.append(record)
            }
        }

        if let kg = weightKg, kg > 0 {
            let record = WeightRecord(
                farmId: task.farmId,
                animalId: task.animalId,
                date: Date(),
                weightKg: kg,
                taskId: task.id
            )
            if isDemoMode {
                weightRecords.append(record)
            } else {
                store.addWeightRecord(record)
                weightRecords.append(record)
            }
        }

        var updated = task
        updated.status = .completed
        updated.assignedTo = CareTask.normalizedAssignee(updated.assignedTo)
        updated.completedAt = Date()
        updated.milkVolume = milkVolume
        updated.weightKg = weightKg
        updated.notes = notes
        updated.modifiedAt = Date()
        if !isDemoMode { store.upsertTask(updated) }
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx] = updated
        }
        return .success(())
    }

    // MARK: - Add Task

    func addTask(_ task: CareTask) {
        var t = task
        t.assignedTo = CareTask.normalizedAssignee(t.assignedTo)
        guard !isDemoMode else { tasks.append(t); return }
        if t.farmId.isEmpty { t.farmId = store.activeFarm?.id ?? "" }
        store.upsertTask(t)
        tasks.append(t)
    }

    func addDailyRepeatingTasks(taskTypeId: String, animalId: String, assignedTo: String, time: Date) {
        let cal = Calendar.current
        let timeComponents = cal.dateComponents([.hour, .minute], from: time)
        let farmId = store.activeFarm?.id ?? ""
        for day in 0..<30 {
            guard let date = cal.date(byAdding: .day, value: day, to: Date()),
                  let scheduled = cal.date(bySettingHour: timeComponents.hour ?? 6,
                                           minute: timeComponents.minute ?? 0,
                                           second: 0, of: date)
            else { continue }
            let status: TaskStatus = scheduled <= Date() ? .pending : .future
            let task = CareTask(
                farmId: farmId,
                taskTypeId: taskTypeId,
                animalId: animalId,
                assignedTo: assignedTo,
                scheduledTime: scheduled,
                status: status
            )
            addTask(task)
        }
    }

    func deleteTask(id: String) {
        guard !isDemoMode else { tasks.removeAll { $0.id == id }; return }
        store.deleteTask(id: id)
        tasks.removeAll { $0.id == id }
    }

    // MARK: - Animals

    func addAnimal(_ animal: Animal) {
        guard !isDemoMode else { animals.append(animal); return }
        var a = animal
        if a.farmId.isEmpty { a.farmId = store.activeFarm?.id ?? "" }
        store.upsertAnimal(a)
        animals.append(a)
    }

    func updateAnimal(_ animal: Animal) {
        guard !isDemoMode else {
            if let idx = animals.firstIndex(where: { $0.id == animal.id }) { animals[idx] = animal }
            return
        }
        store.upsertAnimal(animal)
        if let idx = animals.firstIndex(where: { $0.id == animal.id }) {
            animals[idx] = animal
        }
    }

    func deleteAnimal(id: String) {
        guard !isDemoMode else { animals.removeAll { $0.id == id }; return }
        store.deleteAnimal(id: id)
        animals.removeAll { $0.id == id }
    }

    var activeAnimals: [Animal] {
        animals.filter { $0.status == .healthy }
    }

    // MARK: - Task Types

    func addTaskType(_ type: TaskType) {
        guard !isDemoMode else { taskTypes.append(type); return }
        var t = type
        if t.farmId.isEmpty { t.farmId = store.activeFarm?.id ?? "" }
        store.upsertTaskType(t)
        taskTypes.append(t)
    }

    func deleteTaskType(id: String) {
        guard !isDemoMode else { taskTypes.removeAll { $0.id == id }; return }
        store.deleteTaskType(id: id)
        taskTypes.removeAll { $0.id == id }
    }

    func taskType(for task: CareTask) -> TaskType? {
        taskTypes.first { $0.id == task.taskTypeId }
    }

    // MARK: - Missed Tasks

    func markMissedTasks(graceMinutes: Double = 60) {
        guard !isDemoMode else { return }
        let cutoff = Date().addingTimeInterval(-graceMinutes * 60)
        var changed = false
        for i in tasks.indices {
            guard tasks[i].status == .pending else { continue }
            if tasks[i].scheduledTime < cutoff {
                tasks[i].status = .missed
                tasks[i].modifiedAt = Date()
                store.upsertTask(tasks[i])
                changed = true
            }
        }
        if changed {
            tasks = store.loadTasks()
        }
    }

    // MARK: - Supplies

    func addSupply(_ supply: Supply) {
        guard !isDemoMode else { supplies.append(supply); return }
        var s = supply
        if s.farmId.isEmpty { s.farmId = store.activeFarm?.id ?? "" }
        store.upsertSupply(s)
        supplies.append(s)
    }

    func updateSupply(_ supply: Supply) {
        guard !isDemoMode else {
            if let idx = supplies.firstIndex(where: { $0.id == supply.id }) { supplies[idx] = supply }
            return
        }
        store.upsertSupply(supply)
        if let idx = supplies.firstIndex(where: { $0.id == supply.id }) {
            supplies[idx] = supply
        }
    }

    func deleteSupply(id: String) {
        guard !isDemoMode else {
            supplies.removeAll { $0.id == id }
            supplyUsage.removeAll { $0.supplyId == id }
            supplyRestocks.removeAll { $0.supplyId == id }
            return
        }
        store.deleteSupply(id: id)
        supplies.removeAll        { $0.id == id }
        supplyUsage.removeAll     { $0.supplyId == id }
        supplyRestocks.removeAll  { $0.supplyId == id }
    }

    func restockSupply(id: String, quantity: Double, unitCostAtRestock: Double) {
        guard var supply = supply(id: id) else { return }
        supply.currentStock += quantity
        supply.modifiedAt = Date()
        updateSupply(supply)
        let restock = SupplyRestock(
            farmId: supply.farmId,
            supplyId: id,
            quantityAdded: quantity,
            unitCostAtRestock: unitCostAtRestock,
            totalCost: quantity * unitCostAtRestock
        )
        if isDemoMode {
            supplyRestocks.append(restock)
        } else {
            store.addSupplyRestock(restock)
            supplyRestocks.append(restock)
        }
    }

    func supply(id: String) -> Supply? {
        supplies.first { $0.id == id }
    }

    private func deductSupply(id: String, qty: Double, taskId: String) {
        guard var s = supply(id: id) else { return }
        let cost = qty * s.unitCost
        s.currentStock = max(0, s.currentStock - qty)
        s.modifiedAt = Date()
        updateSupply(s)
        let usage = SupplyUsage(
            farmId: s.farmId,
            supplyId: id,
            taskId: taskId,
            quantityUsed: qty,
            totalCost: cost
        )
        if isDemoMode {
            supplyUsage.append(usage)
        } else {
            store.addSupplyUsage(usage)
            supplyUsage.append(usage)
        }
    }

    var lowStockSupplies: [Supply] { supplies.filter { $0.isLowStock } }

    // MARK: - Monthly Stats

    func monthlyStats(for date: Date) -> MonthlyStats {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: date)

        let monthTasks = tasks.filter {
            let tc = cal.dateComponents([.year, .month], from: $0.scheduledTime)
            return tc.year == comps.year && tc.month == comps.month
        }
        let monthMilk = milkRecords.filter {
            let mc = cal.dateComponents([.year, .month], from: $0.date)
            return mc.year == comps.year && mc.month == comps.month
        }
        let monthUsage = supplyUsage.filter {
            let uc = cal.dateComponents([.year, .month], from: $0.date)
            return uc.year == comps.year && uc.month == comps.month
        }

        return MonthlyStats(
            totalTasks:     monthTasks.count,
            completedTasks: monthTasks.filter { $0.status == .completed }.count,
            missedTasks:    monthTasks.filter { $0.status == .missed }.count,
            totalMilkLitres: monthMilk.reduce(0) { $0 + $1.volumeLitres },
            totalSupplyCost: monthUsage.reduce(0) { $0 + $1.totalCost },
            dailyMilk:       dailyMilkData(month: date),
            topSupplies:     topSupplyUsage(usage: monthUsage)
        )
    }

    private func dailyMilkData(month: Date) -> [DailyMilk] {
        let cal = Calendar.current
        guard let range = cal.range(of: .day, in: .month, for: month),
              let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: month))
        else { return [] }

        return range.compactMap { day -> DailyMilk? in
            guard let date = cal.date(byAdding: .day, value: day - 1, to: monthStart) else { return nil }
            let vol = milkRecords.filter { cal.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.volumeLitres }
            return DailyMilk(day: day, volume: vol)
        }
    }

    private func topSupplyUsage(usage: [SupplyUsage]) -> [SupplyUsageSummary] {
        var grouped: [String: SupplyUsageSummary] = [:]
        for u in usage {
            let supply = self.supply(id: u.supplyId)
            if grouped[u.supplyId] == nil {
                grouped[u.supplyId] = SupplyUsageSummary(
                    supplyId: u.supplyId,
                    supplyName: supply?.name ?? "Unknown",
                    category: supply?.category ?? .feed,
                    totalQty: 0,
                    taskCount: 0,
                    totalCost: 0
                )
            }
            grouped[u.supplyId]?.totalQty += u.quantityUsed
            grouped[u.supplyId]?.taskCount += 1
            grouped[u.supplyId]?.totalCost += u.totalCost
        }
        return Array(grouped.values).sorted { $0.totalCost > $1.totalCost }
    }

    // MARK: - Weight Records

    func weightHistory(for animalId: String) -> [WeightRecord] {
        weightRecords
            .filter { $0.animalId == animalId }
            .sorted { $0.date < $1.date }
    }

    func latestWeight(for animalId: String) -> WeightRecord? {
        weightHistory(for: animalId).last
    }

    func weightGain(for animalId: String) -> Double? {
        let history = weightHistory(for: animalId)
        guard history.count >= 2 else { return nil }
        return history.last!.weightKg - history.first!.weightKg
    }

    // MARK: - Auth

    func signIn(name: String, email: String, method: String) {
        userName = name
        userEmail = email
        authMethod = method
        isAuthenticated = true
        UserDefaults.standard.set(name, forKey: "userName")
        UserDefaults.standard.set(email, forKey: "userEmail")
        UserDefaults.standard.set(method, forKey: "authMethod")
        UserDefaults.standard.set(true, forKey: "isAuthenticated")
    }

    func signOut() {
        userName = ""
        userEmail = ""
        authMethod = ""
        isAuthenticated = false
        UserDefaults.standard.removeObject(forKey: "userName")
        UserDefaults.standard.removeObject(forKey: "userEmail")
        UserDefaults.standard.removeObject(forKey: "authMethod")
        UserDefaults.standard.removeObject(forKey: "isAuthenticated")
    }

    func restoreSession() {
        isAuthenticated = UserDefaults.standard.bool(forKey: "isAuthenticated")
        userName        = UserDefaults.standard.string(forKey: "userName") ?? ""
        userEmail       = UserDefaults.standard.string(forKey: "userEmail") ?? ""
        authMethod      = UserDefaults.standard.string(forKey: "authMethod") ?? ""
    }

    func canCompleteTask(_ task: CareTask) -> Bool {
        guard let tt = taskType(for: task), let sid = tt.defaultSupplyId, let qty = tt.defaultSupplyQty else {
            return true
        }
        return supply(id: sid)?.currentStock ?? 0 >= qty
    }

    // MARK: - Achievements

    var achievements: [Achievement] {
        [
            makeStreakAchievement(
                id: "streak-3", title: "On a Roll",
                description: "Complete all tasks for 3 days in a row",
                icon: "flame", color: "MifugoOrange", target: 3
            ),
            makeStreakAchievement(
                id: "streak-7", title: "Week Warrior",
                description: "Complete all tasks for 7 days in a row",
                icon: "flame.fill", color: "MifugoOrange", target: 7
            ),
            makeStreakAchievement(
                id: "streak-30", title: "Iron Farmer",
                description: "Complete all tasks for 30 days in a row",
                icon: "shield.fill", color: "MifugoGreen", target: 30
            ),
            makeProductionAchievement(
                id: "milk-week-100", title: "Century Litres",
                description: "Produce 100L of milk in a single week",
                icon: "drop.fill", color: "MifugoGreen", target: 100, window: .week
            ),
            makeProductionAchievement(
                id: "milk-month-400", title: "Big Producer",
                description: "Produce 400L of milk in a month",
                icon: "drop.fill", color: "MifugoGreen", target: 400, window: .month
            ),
            makeProductionAchievement(
                id: "milk-total-1000", title: "Thousand Litres",
                description: "Log 1,000L total milk production",
                icon: "star.fill", color: "MifugoDarkGreen", target: 1000, window: .allTime
            ),
            makeWeightMilestone(
                id: "weight-calf-100", title: "Calf Champion",
                description: "A calf reaches 100kg",
                icon: "scalemass.fill", color: "MifugoOrange",
                targetKg: 100, stages: [.calf, .growth]
            ),
            makeWeightMilestone(
                id: "weight-heifer-300", title: "Growing Strong",
                description: "A heifer reaches 300kg",
                icon: "scalemass.fill", color: "MifugoGreen",
                targetKg: 300, stages: [.heifer, .growth]
            ),
            makeAnimalCountAchievement(
                id: "herd-5", title: "Growing Herd",
                description: "Have 5 healthy animals on the farm",
                icon: "hare.fill", color: "MifugoGreen", target: 5
            ),
            makeAnimalCountAchievement(
                id: "herd-10", title: "Full Farm",
                description: "Have 10 healthy animals on the farm",
                icon: "pawprint.fill", color: "MifugoDarkGreen", target: 10
            )
        ]
    }

    var earnedAchievements:   [Achievement] { achievements.filter { $0.isEarned } }
    var unearnedAchievements: [Achievement] { achievements.filter { !$0.isEarned } }

    // MARK: - Streak Calculation

    var currentTaskStreak: Int {
        let cal = Calendar.current
        var streak = 0
        var checkDate = cal.startOfDay(for: Date())

        for _ in 0..<365 {
            let dayTasks = tasks.filter { cal.isDate($0.scheduledTime, inSameDayAs: checkDate) }

            if dayTasks.isEmpty {
                checkDate = cal.date(byAdding: .day, value: -1, to: checkDate)!
                continue
            }

            if cal.isDateInToday(checkDate) {
                if dayTasks.contains(where: { $0.status == .missed }) { break }
                streak += 1
            } else {
                guard dayTasks.allSatisfy({ $0.status == .completed }) else { break }
                streak += 1
            }

            checkDate = cal.date(byAdding: .day, value: -1, to: checkDate)!
        }
        return streak
    }

    // MARK: - Achievement Builders

    private func makeStreakAchievement(
        id: String, title: String, description: String,
        icon: String, color: String, target: Int
    ) -> Achievement {
        let current = Double(min(currentTaskStreak, target))
        let earned  = currentTaskStreak >= target
        return Achievement(
            id: id, type: .streak, title: title, description: description,
            icon: icon, color: color,
            earnedAt: earned ? Date() : nil,
            progress: current / Double(target),
            currentValue: current, targetValue: Double(target)
        )
    }

    private enum MilkWindow { case week, month, allTime }

    private func makeProductionAchievement(
        id: String, title: String, description: String,
        icon: String, color: String, target: Double, window: MilkWindow
    ) -> Achievement {
        let cal = Calendar.current
        let now = Date()
        let filtered: [MilkRecord]
        switch window {
        case .week:    filtered = milkRecords.filter { $0.date >= cal.date(byAdding: .day,   value: -7,  to: now)! }
        case .month:   filtered = milkRecords.filter { $0.date >= cal.date(byAdding: .month, value: -1,  to: now)! }
        case .allTime: filtered = milkRecords
        }
        let total  = filtered.reduce(0) { $0 + $1.volumeLitres }
        let earned = total >= target
        return Achievement(
            id: id, type: .production, title: title, description: description,
            icon: icon, color: color,
            earnedAt: earned ? (filtered.last?.date ?? now) : nil,
            progress: min(total, target) / target,
            currentValue: total, targetValue: target
        )
    }

    private func makeWeightMilestone(
        id: String, title: String, description: String,
        icon: String, color: String, targetKg: Double, stages: [AnimalStage]
    ) -> Achievement {
        let best   = animals.filter { stages.contains($0.stage) }
                            .compactMap { latestWeight(for: $0.id)?.weightKg }.max() ?? 0
        let earned = best >= targetKg
        return Achievement(
            id: id, type: .milestone, title: title, description: description,
            icon: icon, color: color,
            earnedAt: earned ? Date() : nil,
            progress: min(best, targetKg) / targetKg,
            currentValue: best, targetValue: targetKg
        )
    }

    private func makeAnimalCountAchievement(
        id: String, title: String, description: String,
        icon: String, color: String, target: Int
    ) -> Achievement {
        let count = Double(activeAnimals.count)
        let tgt   = Double(target)
        return Achievement(
            id: id, type: .milestone, title: title, description: description,
            icon: icon, color: color,
            earnedAt: count >= tgt ? Date() : nil,
            progress: min(count, tgt) / tgt,
            currentValue: count, targetValue: tgt
        )
    }
}

// MARK: - Achievement Model

struct Achievement: Identifiable, Codable, Equatable {
    var id: String
    var type: AchievementType
    var title: String
    var description: String
    var icon: String
    var color: String
    var earnedAt: Date?
    var isEarned: Bool { earnedAt != nil }
    var progress: Double
    var currentValue: Double
    var targetValue: Double
}

enum AchievementType: String, Codable, CaseIterable {
    case streak     = "STREAK"
    case production = "PRODUCTION"
    case milestone  = "MILESTONE"
}

// MARK: - Supporting Types

struct MonthlyStats {
    var totalTasks: Int
    var completedTasks: Int
    var missedTasks: Int
    var totalMilkLitres: Double
    var totalSupplyCost: Double
    var dailyMilk: [DailyMilk]
    var topSupplies: [SupplyUsageSummary]

    var completionRate: Double {
        totalTasks == 0 ? 0 : Double(completedTasks) / Double(totalTasks)
    }
}

struct DailyMilk: Identifiable {
    var id: Int { day }
    var day: Int
    var volume: Double
}

struct SupplyUsageSummary: Identifiable {
    var id: String { supplyId }
    var supplyId: String
    var supplyName: String
    var category: SupplyCategory
    var totalQty: Double
    var taskCount: Int
    var totalCost: Double
}

// MARK: - Alerts & Task Extensions

extension AppViewModel {

    var farms: [MifugoFarm] {
        DataStore.shared.loadFarms()
    }

    func addFarm(_ farm: MifugoFarm) {
        // Never write the farm list directly here. `activateRealFarm` owns the
        // single-farm invariant: it updates an existing farm in place and only
        // appends when no real farm exists.
        DataStore.shared.activateRealFarm(farm: farm)
        objectWillChange.send()
        reload()
    }

    func updateFarm(_ farm: MifugoFarm) {
        var list = DataStore.shared.loadFarms()
        guard let idx = list.firstIndex(where: { $0.id == farm.id }) else { return }
        list[idx] = farm
        DataStore.shared.saveFarms(list)
        if DataStore.shared.activeFarm?.id == farm.id {
            DataStore.shared.activateRealFarm(farm: farm)
        }
        objectWillChange.send()
        reload()
    }

    func deleteFarm(_ farm: MifugoFarm) {
        let remaining = DataStore.shared.loadFarms().filter { $0.id != farm.id }
        DataStore.shared.saveFarms(remaining)
        if DataStore.shared.activeFarm?.id == farm.id {
            if let next = remaining.first {
                DataStore.shared.activateRealFarm(farm: next)
            } else {
                DataStore.shared.clearActiveFarm()
            }
        }
        objectWillChange.send()
        reload()
    }

    var userPhone: String {
        get { UserDefaults.standard.string(forKey: "userPhone") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "userPhone") }
    }

    var profileImageData: Data? {
        get { UserDefaults.standard.data(forKey: "profileImage") }
        set { UserDefaults.standard.set(newValue, forKey: "profileImage") }
    }

    func updateUserProfile(name: String, phone: String) {
        userName = name
        userPhone = phone
        UserDefaults.standard.set(name, forKey: "userName")
        UserDefaults.standard.set(phone, forKey: "userPhone")
    }

    func saveProfileImage(_ data: Data) {
        profileImageData = data
    }

    func clearAllAlerts() {
        alerts.removeAll()
    }

    func clearOldAlerts(daysOld: Int = 30) {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -daysOld, to: Date()) ?? Date()
        alerts.removeAll { $0.date < cutoffDate && $0.isRead }
    }

    func getAlertsByCategory(_ category: MifugoAlert.AlertCategory) -> [MifugoAlert] {
        return alerts.filter { $0.category == category }
    }

    func getUnreadCountByCategory(_ category: MifugoAlert.AlertCategory) -> Int {
        return alerts.filter { $0.category == category && !$0.isRead }.count
    }

    func updateTask(_ task: CareTask) {
        var normalized = task
        normalized.assignedTo = CareTask.normalizedAssignee(normalized.assignedTo)
        guard !isDemoMode else {
            if let idx = tasks.firstIndex(where: { $0.id == task.id }) { tasks[idx] = normalized }
            return
        }
        var updated = normalized
        updated.modifiedAt = Date()
        store.upsertTask(updated)
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx] = updated
        }
    }

    func deleteFutureTasks(from task: CareTask) {
        let cutoff = task.scheduledTime
        let toDelete = tasks.filter { t in
            t.taskTypeId == task.taskTypeId &&
            t.animalId   == task.animalId   &&
            t.cadence    == task.cadence     &&
            t.scheduledTime >= cutoff        &&
            t.status != .completed
        }
        if !isDemoMode {
            for t in toDelete { store.deleteTask(id: t.id) }
        }
        tasks.removeAll { t in toDelete.contains(where: { $0.id == t.id }) }
    }

    func updateTaskType(_ type: TaskType) {
        if !isDemoMode {
            store.upsertTaskType(type)
        }
        if let idx = taskTypes.firstIndex(where: { $0.id == type.id }) {
            taskTypes[idx] = type
        }

        guard let newAssignee = type.assignedTo, !newAssignee.isEmpty else { return }
        var changed = false
        for i in tasks.indices {
            guard tasks[i].taskTypeId == type.id,
                  tasks[i].status == .pending || tasks[i].status == .future
            else { continue }
            tasks[i].assignedTo = newAssignee
            if !isDemoMode { store.upsertTask(tasks[i]) }
            changed = true
        }
        if changed { tasks = tasks }
    }

    func editFutureTasks(
        from task: CareTask,
        newAnimalId: String,
        newAssignedTo: String,
        newTime: Date,
        newIntervalDays: Int?
    ) {
        let cal     = Calendar.current
        let cutoff  = task.scheduledTime
        let tComp   = cal.dateComponents([.hour, .minute], from: newTime)

        var futureTasks = tasks.filter { t in
            t.taskTypeId == task.taskTypeId &&
            t.animalId   == task.animalId   &&
            t.cadence    == task.cadence     &&
            t.scheduledTime >= cutoff        &&
            t.status != .completed
        }
            .sorted { $0.scheduledTime < $1.scheduledTime }

        if let newDays = newIntervalDays, task.cadence == .interval, !futureTasks.isEmpty {
            var anchor = futureTasks[0].scheduledTime
            for i in futureTasks.indices {
                if let newDate = cal.date(bySettingHour: tComp.hour ?? 6,
                                          minute: tComp.minute ?? 0,
                                          second: 0, of: anchor) {
                    futureTasks[i].scheduledTime = newDate
                    futureTasks[i].intervalDays  = newDays
                }
                futureTasks[i].animalId    = newAnimalId
                futureTasks[i].assignedTo  = newAssignedTo
                if let next = cal.date(byAdding: .day, value: newDays, to: anchor) {
                    anchor = next
                }
            }
        } else {
            for i in futureTasks.indices {
                let dComp = cal.dateComponents([.year, .month, .day], from: futureTasks[i].scheduledTime)
                var merged = DateComponents()
                merged.year = dComp.year; merged.month  = dComp.month; merged.day = dComp.day
                merged.hour = tComp.hour; merged.minute = tComp.minute; merged.second = 0
                if let newDate = cal.date(from: merged) {
                    futureTasks[i].scheduledTime = newDate
                }
                futureTasks[i].animalId   = newAnimalId
                futureTasks[i].assignedTo = newAssignedTo
            }
        }

        for updated in futureTasks {
            if !isDemoMode { store.upsertTask(updated) }
            if let idx = tasks.firstIndex(where: { $0.id == updated.id }) {
                tasks[idx] = updated
            }
        }
    }

    var notificationBadgeCount: Int {
        guard !isDemoMode else { return 0 }
        let overdue = tasks.filter { effectiveStatus(for: $0) == .missed }.count
        let unread  = alerts.filter { !$0.isRead }.count
        return overdue + unread
    }

    func markAlertRead(_ id: UUID) {
        guard let idx = alerts.firstIndex(where: { $0.id == id }) else { return }
        alerts[idx].isRead = true
    }

    func markAllAlertsRead() {
        for idx in alerts.indices { alerts[idx].isRead = true }
    }

    func deleteAlerts(at offsets: IndexSet) {
        alerts.remove(atOffsets: offsets)
    }

    func generateAlerts() {
        guard !isDemoMode else { alerts = []; return }
        var fresh: [MifugoAlert] = []
        let now = Date()

        if notifPrefs.overdueTasks {
            let overdue = tasks.filter { effectiveStatus(for: $0) == .missed }
            if !overdue.isEmpty {
                let names = overdue.prefix(2)
                    .compactMap { taskType(for: $0)?.name }
                    .joined(separator: ", ")
                fresh.append(MifugoAlert(
                    category: .task,
                    title: "\(overdue.count) overdue task\(overdue.count == 1 ? "" : "s")",
                    subtitle: names,
                    date: now
                ))
            }
        }

        if notifPrefs.lowStock {
            let low = lowStockSupplies
            if !low.isEmpty {
                fresh.append(MifugoAlert(
                    category: .supply,
                    title: "\(low.count) supply item\(low.count == 1 ? "" : "s") low",
                    subtitle: low.prefix(2).map { $0.name }.joined(separator: ", "),
                    date: now
                ))
            }
        }

        if notifPrefs.vaccinationDue {
            let leadSeconds = TimeInterval(notifPrefs.vaccinationLeadDays * 86_400)
            let upcoming = tasks.filter { task in
                guard let tt = taskType(for: task), tt.category == .vaccination else { return false }
                let diff = task.scheduledTime.timeIntervalSince(now)
                return diff > 0 && diff <= leadSeconds
            }
            for task in upcoming {
                let name   = taskType(for: task)?.name ?? "Vaccination"
                let animal = animals.first { $0.id == task.animalId }?.name ?? "animal"
                let dateStr = task.scheduledTime.formatted(date: .abbreviated, time: .omitted)
                fresh.append(MifugoAlert(
                    category: .health,
                    title: "\(name) due soon",
                    subtitle: "\(animal) · \(dateStr)",
                    date: now
                ))
            }
        }

        if notifPrefs.intervalTaskReminder {
            let leadSeconds = TimeInterval(notifPrefs.intervalTaskLeadDays * 86_400)
            let upcoming = tasks.filter { task in
                guard let tt = taskType(for: task),
                      tt.category != .vaccination else { return false }
                let diff = task.scheduledTime.timeIntervalSince(now)
                return diff > 0 && diff <= leadSeconds
            }
            for task in upcoming {
                let name   = taskType(for: task)?.name ?? "Task"
                let animal = animals.first { $0.id == task.animalId }?.name ?? "animal"
                fresh.append(MifugoAlert(
                    category: .task,
                    title: "\(name) coming up",
                    subtitle: "\(animal) · due \(task.scheduledTime.formatted(date: .abbreviated, time: .omitted))",
                    date: now
                ))
            }
        }

        if notifPrefs.breedingAlert {
            let breedingTasks = tasks.filter { task in
                guard let tt = taskType(for: task) else { return false }
                return tt.category == .breeding && effectiveStatus(for: task) == .pending
            }
            for task in breedingTasks {
                let name   = taskType(for: task)?.name ?? "Breeding task"
                let animal = animals.first { $0.id == task.animalId }?.name ?? "animal"
                fresh.append(MifugoAlert(
                    category: .breeding,
                    title: name,
                    subtitle: animal,
                    date: task.scheduledTime
                ))
            }
        }

        if notifPrefs.weightCheckDue {
            let thirtyDaysAgo = Date().addingTimeInterval(-30 * 86_400)
            let overdueWeigh = animals.filter { animal in
                guard animal.status == .healthy else { return false }
                let lastWeight = latestWeight(for: animal.id)
                return lastWeight == nil || lastWeight!.date < thirtyDaysAgo
            }
            if !overdueWeigh.isEmpty {
                fresh.append(MifugoAlert(
                    category: .growth,
                    title: "\(overdueWeigh.count) animal\(overdueWeigh.count == 1 ? "" : "s") need weighing",
                    subtitle: overdueWeigh.prefix(2).map { $0.name }.joined(separator: ", "),
                    date: now
                ))
            }
        }

        
        
        
        var mergedAlerts: [MifugoAlert] = []
        for existingAlert in alerts where !existingAlert.isRead {
            let isRecent = Calendar.current.dateComponents([.day], from: existingAlert.date, to: now).day ?? 0 < 7
            if isRecent { mergedAlerts.append(existingAlert) }
        }
        for newAlert in fresh {
            let isDuplicate = mergedAlerts.contains { existing in
                existing.title == newAlert.title &&
                existing.subtitle == newAlert.subtitle &&
                existing.category == newAlert.category
            }
            if !isDuplicate { mergedAlerts.append(newAlert) }
        }
        alerts = Array(mergedAlerts.sorted { $0.date > $1.date }.prefix(50))
    }

    // MARK: - Demo Mode

    var isDemoMode: Bool {
        DataStore.shared.isDemoMode
    }

    // MARK: - Exit Demo

    func exitDemoToRealFarm() {
        // Restore the existing real farm when there is one. Forcing the farm
        // creation wizard here made every demo ⇄ live round-trip look like a
        // brand-new farm setup.
        returnToLiveFarm()
    }

    func returnToLiveFarm() {
        let existingFarms = DataStore.shared.loadFarms()

        // If a real farm already exists, restore it. Never re-onboard and never
        // create a second farm just because the user visited demo mode.
        if let farm = existingFarms.first(where: { $0.id == DataStore.shared.activeFarm?.id })
            ?? existingFarms.first {
            DataStore.shared.activateRealFarm(farm: farm)
            OnboardingCoordinator.shared.returnToLiveWithExistingFarm()
            objectWillChange.send()
            reload()
            return
        }

        // No real farm exists — first-ever real farm creation. Leave demo mode
        // before showing the wizard so the app is no longer in demo state.
        DataStore.shared.deactivateDemoMode()
        OnboardingCoordinator.shared.jumpToFarmCreation()
        reload()
    }
    // In AppViewModel extension

    func returnToDemoMode() {
        DataStore.shared.activateDemoMode()
        OnboardingCoordinator.shared.step = .completed
        objectWillChange.send()
        reload()
    }
}

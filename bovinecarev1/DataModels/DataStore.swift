// MifugoCare — DataStore.swift
// Persistence: UserDefaults (offline cache) + optional CloudKit sync
// Klaxon Digital · March 2026
// Updated: November 2026 — farm ownership, demo mode, single-farm enforcement

import Foundation
import CloudKit
import UserNotifications

// MARK: - Notification

extension Notification.Name {
    static let dataStoreDidSync = Notification.Name("MifugoCare.dataStoreDidSync")
}

// MARK: - DataStore

final class DataStore {

    static let shared = DataStore()

    private let defaults  = UserDefaults.standard
    // Only create the CloudKit container when the app actually has an iCloud
    // identity. CKContainer(identifier:) traps when the iCloud entitlement is
    // not applied (unsigned simulator builds, previews, tests) or when the
    // device has no iCloud account. The app is offline-first, so skipping
    // CloudKit is safe.
    private let container: CKContainer? = {
        guard FileManager.default.ubiquityIdentityToken != nil else { return nil }
        return CKContainer(identifier: "iCloud.com.klaxondigital.bovinecarev1")
    }()
    private var privateDB: CKDatabase? { container?.privateCloudDatabase }

    // MARK: - Active farm / mode

    private(set) var activeFarm: MifugoFarm?
    private(set) var isDemoMode: Bool = false

    private init() {
        setupSubscription()
        cleanupDuplicateFarms()
        restoreActiveFarm()
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Farm activation
    // ─────────────────────────────────────────────────────────────────────────

    func loadFarms() -> [MifugoFarm] {
        loadLocal([MifugoFarm].self, forKey: LocalKeys.farms) ?? []
    }

    func saveFarms(_ farms: [MifugoFarm]) {
        saveLocal(farms, forKey: LocalKeys.farms)
    }

    func activateRealFarm(farm: MifugoFarm) {
        deactivateDemoMode()

        // Heal any duplicate farm list left behind by older builds before
        // deciding whether this farm is new.
        cleanupDuplicateFarms()

        var farms = loadFarms()
        let resolved: MifugoFarm

        // Exact id match — update the record in place.
        if let idx = farms.firstIndex(where: { $0.id == farm.id }) {
            farms[idx] = farm
            resolved = farm
        }
        // Same name — treat as the same farm, update in place.
        else if let idx = farms.firstIndex(where: { $0.name == farm.name }) {
            var existing = farms[idx]
            existing.name       = farm.name
            existing.ownerName  = farm.ownerName
            existing.modifiedAt = Date()
            farms[idx] = existing
            resolved = existing
        }
        // Single-farm product: a different farm never gets appended. This is
        // the invariant that stops demo ⇄ live switching from growing the list.
        else if let existing = farms.first {
            print("⚠️ activateRealFarm: '\(farm.name)' ignored; keeping existing farm '\(existing.name)'.")
            resolved = existing
        }
        // Genuinely new — only possible when no real farm exists yet.
        else {
            farms = [farm]
            resolved = farm
        }

        saveFarms(farms)
        ckSave(resolved.ckRecord)
        activeFarm = resolved
        defaults.set(resolved.id, forKey: "activeFarmId")
        defaults.set(false, forKey: "demo.active")
    }

    func activateDemoMode() {
        isDemoMode = true
        defaults.set(true, forKey: "demo.active")
        defaults.removeObject(forKey: "activeFarmId")
        activeFarm = nil
        DemoDataStore.shared.seedIfNeeded()
    }

    func deactivateDemoMode() {
        isDemoMode = false
        defaults.set(false, forKey: "demo.active")
    }

    func restoreActiveFarm() {
        isDemoMode = defaults.bool(forKey: "demo.active")
        guard !isDemoMode else {
            activeFarm = nil
            return
        }
        let farms = loadFarms()
        if let id = defaults.string(forKey: "activeFarmId"),
           let farm = farms.first(where: { $0.id == id }) {
            activeFarm = farm
        } else if let farm = farms.first {
            // Repair a missing/stale activeFarmId instead of behaving like an
            // empty farm (which previously could send the user into creation).
            activeFarm = farm
            defaults.set(farm.id, forKey: "activeFarmId")
        } else {
            activeFarm = nil
        }
    }

    func switchToFarm(_ farm: MifugoFarm) {
        isDemoMode = false
        activeFarm = farm
        defaults.set(farm.id, forKey: "activeFarmId")
        defaults.set(false, forKey: "demo.active")
    }

    /// Clears the active farm pointer without deleting the stored farm.
    func clearActiveFarm() {
        activeFarm = nil
        defaults.removeObject(forKey: "activeFarmId")
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Cleanup duplicates
    // ─────────────────────────────────────────────────────────────────────────

    private func cleanupDuplicateFarms() {
        let farms = loadFarms()
        guard farms.count > 1 else { return }

        // Prefer the farm the app was last using, then the oldest record.
        let activeId = defaults.string(forKey: "activeFarmId")
        let sorted = farms.sorted { $0.createdAt < $1.createdAt }
        let keeper = farms.first(where: { $0.id == activeId }) ?? sorted[0]
        let keeperId = keeper.id
        let droppedIds = Set(farms.map { $0.id }).subtracting([keeperId])

        var animals = loadLocal([Animal].self, forKey: LocalKeys.animals) ?? []
        for i in animals.indices where droppedIds.contains(animals[i].farmId) {
            animals[i].farmId = keeperId
        }
        saveAnimals(animals)

        var tasks = loadLocal([CareTask].self, forKey: LocalKeys.careTasks) ?? []
        for i in tasks.indices where droppedIds.contains(tasks[i].farmId) {
            tasks[i].farmId = keeperId
        }
        saveTasks(tasks)

        var taskTypes = loadLocal([TaskType].self, forKey: LocalKeys.taskTypes) ?? []
        for i in taskTypes.indices where droppedIds.contains(taskTypes[i].farmId) {
            taskTypes[i].farmId = keeperId
        }
        saveTaskTypes(taskTypes)

        var supplies = loadLocal([Supply].self, forKey: LocalKeys.supplies) ?? []
        for i in supplies.indices where droppedIds.contains(supplies[i].farmId) {
            supplies[i].farmId = keeperId
        }
        saveSupplies(supplies)

        var milk = loadLocal([MilkRecord].self, forKey: LocalKeys.milkRecords) ?? []
        for i in milk.indices where droppedIds.contains(milk[i].farmId) {
            milk[i].farmId = keeperId
        }
        saveLocal(milk, forKey: LocalKeys.milkRecords)

        var weights = loadLocal([WeightRecord].self, forKey: LocalKeys.weightRecords) ?? []
        for i in weights.indices where droppedIds.contains(weights[i].farmId) {
            weights[i].farmId = keeperId
        }
        saveLocal(weights, forKey: LocalKeys.weightRecords)

        var usage = loadLocal([SupplyUsage].self, forKey: LocalKeys.supplyUsage) ?? []
        for i in usage.indices where droppedIds.contains(usage[i].farmId) {
            usage[i].farmId = keeperId
        }
        saveLocal(usage, forKey: LocalKeys.supplyUsage)

        var restocks = loadLocal([SupplyRestock].self, forKey: LocalKeys.supplyRestocks) ?? []
        for i in restocks.indices where droppedIds.contains(restocks[i].farmId) {
            restocks[i].farmId = keeperId
        }
        saveLocal(restocks, forKey: LocalKeys.supplyRestocks)

        saveFarms([keeper])
        defaults.set(keeperId, forKey: "activeFarmId")

        // Remove the duplicate farm records from iCloud too, otherwise a later
        // CloudKit fetch would merge them straight back in.
        for id in droppedIds {
            ckDelete(recordName: id, type: "Farm")
        }

        print("🧹 cleanupDuplicateFarms: kept \(keeper.name), removed \(droppedIds.count) duplicate(s)")
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Legacy seed
    // ─────────────────────────────────────────────────────────────────────────

    func seedIfNeeded() {
        guard !defaults.bool(forKey: "seeded_v1") else { return }
        let existing = loadAnimals()
        guard existing.isEmpty else {
            defaults.set(true, forKey: "seeded_v1")
            return
        }
        saveLocal(SampleData.animals, forKey: LocalKeys.animals)
        saveLocal(SampleData.supplies, forKey: LocalKeys.supplies)
        saveLocal(SampleData.taskTypes, forKey: LocalKeys.taskTypes)
        saveLocal(SampleData.careTasks, forKey: LocalKeys.careTasks)
        saveLocal(SampleData.milkRecords, forKey: LocalKeys.milkRecords)
        saveLocal(SampleData.supplyUsage, forKey: LocalKeys.supplyUsage)
        saveLocal(SampleData.weightRecords, forKey: LocalKeys.weightRecords)
        defaults.set(true, forKey: "seeded_v1")
        pushAllToCloud()
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Local cache helpers
    // ─────────────────────────────────────────────────────────────────────────

    private func saveLocal<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private func loadLocal<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Scoping helper
    // ─────────────────────────────────────────────────────────────────────────

    private var scopeFarmId: String? {
        guard !isDemoMode, let farm = activeFarm else { return nil }
        return farm.id
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Public load API (farm-scoped)
    // ─────────────────────────────────────────────────────────────────────────

    func loadAnimals() -> [Animal] {
        let all = loadLocal([Animal].self, forKey: LocalKeys.animals) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadTaskTypes() -> [TaskType] {
        let all = loadLocal([TaskType].self, forKey: LocalKeys.taskTypes) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadTasks() -> [CareTask] {
        let all = loadLocal([CareTask].self, forKey: LocalKeys.careTasks) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadMilkRecords() -> [MilkRecord] {
        let all = loadLocal([MilkRecord].self, forKey: LocalKeys.milkRecords) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadSupplies() -> [Supply] {
        let all = loadLocal([Supply].self, forKey: LocalKeys.supplies) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadSupplyUsage() -> [SupplyUsage] {
        let all = loadLocal([SupplyUsage].self, forKey: LocalKeys.supplyUsage) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadSupplyRestocks() -> [SupplyRestock] {
        let all = loadLocal([SupplyRestock].self, forKey: LocalKeys.supplyRestocks) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    func loadWeightRecords() -> [WeightRecord] {
        let all = loadLocal([WeightRecord].self, forKey: LocalKeys.weightRecords) ?? []
        guard let farmId = scopeFarmId else { return [] }
        return all.filter { $0.farmId == farmId }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Animals
    // ─────────────────────────────────────────────────────────────────────────

    func saveAnimals(_ animals: [Animal]) { saveLocal(animals, forKey: LocalKeys.animals) }

    func upsertAnimal(_ animal: Animal) {
        var list = loadLocal([Animal].self, forKey: LocalKeys.animals) ?? []
        if let idx = list.firstIndex(where: { $0.id == animal.id }) { list[idx] = animal } else { list.append(animal) }
        saveAnimals(list)
        if !isDemoMode { ckSave(animal.ckRecord) }
    }

    func deleteAnimal(id: String) {
        let all = loadLocal([Animal].self, forKey: LocalKeys.animals) ?? []
        saveAnimals(all.filter { $0.id != id })
        if !isDemoMode { ckDelete(recordName: id, type: "Animal") }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - TaskTypes
    // ─────────────────────────────────────────────────────────────────────────

    func saveTaskTypes(_ types: [TaskType]) { saveLocal(types, forKey: LocalKeys.taskTypes) }

    func upsertTaskType(_ type: TaskType) {
        var list = loadLocal([TaskType].self, forKey: LocalKeys.taskTypes) ?? []
        if let idx = list.firstIndex(where: { $0.id == type.id }) { list[idx] = type } else { list.append(type) }
        saveTaskTypes(list)
        if !isDemoMode { ckSave(type.ckRecord) }
    }

    func deleteTaskType(id: String) {
        let all = loadLocal([TaskType].self, forKey: LocalKeys.taskTypes) ?? []
        saveTaskTypes(all.filter { $0.id != id })
        if !isDemoMode { ckDelete(recordName: id, type: "TaskType") }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - CareTasks
    // ─────────────────────────────────────────────────────────────────────────

    func saveTasks(_ tasks: [CareTask]) { saveLocal(tasks, forKey: LocalKeys.careTasks) }

    func upsertTask(_ task: CareTask) {
        var list = loadLocal([CareTask].self, forKey: LocalKeys.careTasks) ?? []
        if let idx = list.firstIndex(where: { $0.id == task.id }) { list[idx] = task } else { list.append(task) }
        saveTasks(list)
        if !isDemoMode { ckSave(task.ckRecord) }
    }

    func deleteTask(id: String) {
        let all = loadLocal([CareTask].self, forKey: LocalKeys.careTasks) ?? []
        saveTasks(all.filter { $0.id != id })
        if !isDemoMode { ckDelete(recordName: id, type: "CareTask") }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - MilkRecords
    // ─────────────────────────────────────────────────────────────────────────

    func addMilkRecord(_ record: MilkRecord) {
        var list = loadLocal([MilkRecord].self, forKey: LocalKeys.milkRecords) ?? []
        list.append(record)
        saveLocal(list, forKey: LocalKeys.milkRecords)
        if !isDemoMode { ckSave(record.ckRecord) }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - WeightRecords
    // ─────────────────────────────────────────────────────────────────────────

    func addWeightRecord(_ record: WeightRecord) {
        var list = loadLocal([WeightRecord].self, forKey: LocalKeys.weightRecords) ?? []
        list.append(record)
        saveLocal(list, forKey: LocalKeys.weightRecords)
        if !isDemoMode { ckSave(record.ckRecord) }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Supplies
    // ─────────────────────────────────────────────────────────────────────────

    func saveSupplies(_ supplies: [Supply]) { saveLocal(supplies, forKey: LocalKeys.supplies) }

    func upsertSupply(_ supply: Supply) {
        var list = loadLocal([Supply].self, forKey: LocalKeys.supplies) ?? []
        if let idx = list.firstIndex(where: { $0.id == supply.id }) { list[idx] = supply } else { list.append(supply) }
        saveSupplies(list)
        if !isDemoMode { ckSave(supply.ckRecord) }
    }

    func deleteSupply(id: String) {
        let all = loadLocal([Supply].self, forKey: LocalKeys.supplies) ?? []
        saveSupplies(all.filter { $0.id != id })
        if !isDemoMode { ckDelete(recordName: id, type: "Supply") }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - SupplyUsage
    // ─────────────────────────────────────────────────────────────────────────

    func addSupplyUsage(_ usage: SupplyUsage) {
        var list = loadLocal([SupplyUsage].self, forKey: LocalKeys.supplyUsage) ?? []
        list.append(usage)
        saveLocal(list, forKey: LocalKeys.supplyUsage)
        if !isDemoMode { ckSave(usage.ckRecord) }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - SupplyRestock
    // ─────────────────────────────────────────────────────────────────────────

    func addSupplyRestock(_ restock: SupplyRestock) {
        var list = loadLocal([SupplyRestock].self, forKey: LocalKeys.supplyRestocks) ?? []
        list.append(restock)
        saveLocal(list, forKey: LocalKeys.supplyRestocks)
        if !isDemoMode { ckSave(restock.ckRecord) }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - CloudKit: Save & Delete
    // ─────────────────────────────────────────────────────────────────────────

    private func ckSave(_ record: CKRecord) {
        guard let privateDB else { return }
        let op = CKModifyRecordsOperation(recordsToSave: [record], recordIDsToDelete: nil)
        op.savePolicy = .changedKeys
        op.modifyRecordsResultBlock = { result in
            switch result {
            case .success:
                print("✅ CloudKit saved: \(record.recordType) \(record.recordID.recordName)")
            case .failure(let error):
                print("⚠️ CloudKit save error (\(record.recordType)): \(error.localizedDescription)")
            }
        }
        privateDB.add(op)
    }

    private func ckDelete(recordName: String, type: String) {
        guard let privateDB else { return }
        privateDB.delete(withRecordID: CKRecord.ID(recordName: recordName)) { _, error in
            if let error {
                print("⚠️ CloudKit delete error (\(type)): \(error.localizedDescription)")
            }
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - CloudKit: Full Fetch
    // ─────────────────────────────────────────────────────────────────────────

    func fetchAllFromCloud(completion: (() -> Void)? = nil) {
        guard privateDB != nil else {
            completion?()
            return
        }
        Task {
            await withTaskGroup(of: Void.self) { group in
                group.addTask { await self.fetchRecords(recordType: "Farm",          localKey: LocalKeys.farms,          transform: { MifugoFarm.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "Animal",        localKey: LocalKeys.animals,        transform: { Animal.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "TaskType",      localKey: LocalKeys.taskTypes,      transform: { TaskType.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "CareTask",      localKey: LocalKeys.careTasks,      transform: { CareTask.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "MilkRecord",    localKey: LocalKeys.milkRecords,    transform: { MilkRecord.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "Supply",        localKey: LocalKeys.supplies,       transform: { Supply.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "SupplyUsage",   localKey: LocalKeys.supplyUsage,    transform: { SupplyUsage.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "SupplyRestock", localKey: LocalKeys.supplyRestocks, transform: { SupplyRestock.from(ckRecord: $0) }) }
                group.addTask { await self.fetchRecords(recordType: "WeightRecord",  localKey: LocalKeys.weightRecords,  transform: { WeightRecord.from(ckRecord: $0) }) }
            }
            await MainActor.run {
                // A CloudKit merge can reintroduce a farm record that was
                // already merged locally. Re-assert the single-farm invariant
                // before the UI reloads.
                self.cleanupDuplicateFarms()
                NotificationCenter.default.post(name: .dataStoreDidSync, object: nil)
                completion?()
            }
        }
    }

    private func fetchRecords<T: Codable & Identifiable & Timestamped>(
        recordType: String,
        localKey: String,
        transform: @escaping @Sendable (CKRecord) -> T?
    ) async where T.ID == String {
        guard let db = privateDB else { return }
        let fetched: [T] = await withCheckedContinuation { continuation in
            var accumulated: [T] = []
            let query = CKQuery(recordType: recordType, predicate: NSPredicate(value: true))
            let op    = CKQueryOperation(query: query)
            op.resultsLimit = CKQueryOperation.maximumResults

            op.recordMatchedBlock = { _, result in
                if case .success(let record) = result, let item = transform(record) {
                    accumulated.append(item)
                }
            }

            op.queryResultBlock = { [weak self] result in
                guard let self else { continuation.resume(returning: accumulated); return }
                switch result {
                case .success(let cursor):
                    if let cursor {
                        Task {
                            let rest = await self.fetchNextPage(cursor: cursor, transform: transform)
                            continuation.resume(returning: accumulated + rest)
                        }
                    } else {
                        continuation.resume(returning: accumulated)
                    }
                case .failure(let error):
                    print("⚠️ CloudKit fetch error (\(recordType)): \(error.localizedDescription)")
                    continuation.resume(returning: accumulated)
                }
            }

            db.add(op)
        }

        mergeAndSave(fetched, localKey: localKey)
    }

    private func fetchNextPage<T: Codable & Identifiable>(
        cursor: CKQueryOperation.Cursor,
        transform: @escaping @Sendable (CKRecord) -> T?
    ) async -> [T] where T.ID == String {
        guard let db = privateDB else { return [] }
        return await withCheckedContinuation { continuation in
            var accumulated: [T] = []
            let op = CKQueryOperation(cursor: cursor)

            op.recordMatchedBlock = { _, result in
                if case .success(let record) = result, let item = transform(record) {
                    accumulated.append(item)
                }
            }

            op.queryResultBlock = { [weak self] result in
                guard let self else { continuation.resume(returning: accumulated); return }
                if case .success(let next) = result, let next {
                    Task {
                        let rest = await self.fetchNextPage(cursor: next, transform: transform)
                        continuation.resume(returning: accumulated + rest)
                    }
                } else {
                    continuation.resume(returning: accumulated)
                }
            }

            db.add(op)
        }
    }

    private func mergeAndSave<T: Codable & Identifiable & Timestamped>(
        _ remote: [T],
        localKey: String
    ) where T.ID == String {
        let local: [T] = loadLocal([T].self, forKey: localKey) ?? []
        var merged: [String: T] = [:]

        for item in local { merged[item.id] = item }

        for item in remote {
            if let existing = merged[item.id] {
                if let existingTask = existing as? CareTask, existingTask.status == .completed,
                   let remoteTask = item as? CareTask, remoteTask.status != .completed {
                    print("🛡️ Preserved local completed CareTask \(item.id.prefix(8))")
                    continue
                }
                if item.modifiedAt > existing.modifiedAt {
                    merged[item.id] = item
                }
            } else {
                merged[item.id] = item
            }
        }

        saveLocal(Array(merged.values), forKey: localKey)
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Push all local data
    // ─────────────────────────────────────────────────────────────────────────

    private func pushAllToCloud() {
        loadFarms()         .forEach { ckSave($0.ckRecord) }
        loadAnimals()       .forEach { ckSave($0.ckRecord) }
        loadTaskTypes()     .forEach { ckSave($0.ckRecord) }
        loadTasks()         .forEach { ckSave($0.ckRecord) }
        loadMilkRecords()   .forEach { ckSave($0.ckRecord) }
        loadSupplies()      .forEach { ckSave($0.ckRecord) }
        loadSupplyUsage()   .forEach { ckSave($0.ckRecord) }
        loadSupplyRestocks().forEach { ckSave($0.ckRecord) }
        loadWeightRecords() .forEach { ckSave($0.ckRecord) }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Subscription + permission
    // ─────────────────────────────────────────────────────────────────────────

    private func setupSubscription() {
        guard let privateDB else { return }
        let id = "mifugocare-db-changes-v1"
        privateDB.fetch(withSubscriptionID: id) { [weak self] existing, _ in
            guard existing == nil, let self else { return }
            let sub  = CKDatabaseSubscription(subscriptionID: id)
            let info = CKSubscription.NotificationInfo()
            info.shouldSendContentAvailable = true
            sub.notificationInfo = info
            privateDB.save(sub) { _, error in
                if let error {
                    print("⚠️ CloudKit subscription error: \(error.localizedDescription)")
                } else {
                    print("✅ CloudKit subscription registered")
                }
            }
        }
    }

    /// Deferred until onboarding is complete so the first screen is the farmer's
    /// welcome, not a system permission prompt.
    func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Local cache keys
    // ─────────────────────────────────────────────────────────────────────────

    private enum LocalKeys {
        static let farms          = "farms"
        static let animals        = "animals"
        static let taskTypes      = "taskTypes"
        static let careTasks      = "tasks"
        static let milkRecords    = "milkRecords"
        static let supplies       = "supplies"
        static let supplyUsage    = "supplyUsage"
        static let supplyRestocks = "supplyRestocks"
        static let weightRecords  = "weightRecords"
    }
}

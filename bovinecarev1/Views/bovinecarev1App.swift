
//
//  MifugoCarev5App.swift
//  MifugoCarev5
//
//  Created by Patrick Munyi on 17/03/2026.
//

import SwiftUI
import CloudKit
import GoogleSignIn





@main
struct MifugoCareApp: App {
    @StateObject private var vm = AppViewModel()
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if !coordinator.isOnboardingComplete {
                    OnboardingRootView()
                        .environmentObject(vm)      // ← add this
                } else {
                    ContentView()
                        .environmentObject(vm)
                }
            }
            .tint(Theme.green)
            .onAppear {
                DataStore.shared.restoreActiveFarm()

                // Resume the practice ground exactly where it stopped.
                if coordinator.step.usesDemoData {
                    if !DataStore.shared.isDemoMode {
                        DataStore.shared.activateDemoMode()
                    }
                    DemoScenarioSeeder.seedIfNeeded(coordinator.selections)
                }

                // If a real farm is already stored but onboarding was left on
                // an early step, resume the app instead of prompting again.
                coordinator.recoverInterruptedFarmSetup(
                    hasRealFarm: !DataStore.shared.isDemoMode
                        && !DataStore.shared.loadFarms().isEmpty
                )

                if coordinator.isOnboardingComplete && !DataStore.shared.isDemoMode {
                    DataStore.shared.requestNotificationPermissionIfNeeded()
                }

                vm.reload()
            }
            .onChange(of: coordinator.step) { _, newStep in
                if newStep.usesDemoData {
                    if !DataStore.shared.isDemoMode {
                        DataStore.shared.activateDemoMode()
                    }
                    DemoScenarioSeeder.seedIfNeeded(coordinator.selections)
                }
                if newStep == .completed {
                    DataStore.shared.requestNotificationPermissionIfNeeded()
                }
                vm.reload()
            }
        }
    }
}

// MARK: - AppDelegate (handles remote notifications for CloudKit)

class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Register for CloudKit notifications
        application.registerForRemoteNotifications()

        // Configure Google Sign-In
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(
            clientID: "204190877227-1bb6l8vmns9pgjvq7dh24tojretac7sj.apps.googleusercontent.com"
        )

        return true
    }

    // Handle Google Sign-In redirect
    func application(_ app: UIApplication, open url: URL,
                     options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        return GIDSignIn.sharedInstance.handle(url)
    }

    // Existing CloudKit notification handling...
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        let notification = CKNotification(fromRemoteNotificationDictionary: userInfo)
        guard notification?.notificationType == .database else {
            completionHandler(.noData)
            return
        }
        DataStore.shared.fetchAllFromCloud {
            completionHandler(.newData)
        }
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        // CloudKit handles token automatically
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("⚠️ Remote notification registration failed: \(error.localizedDescription)")
    }
}

// MARK: - Notification name

extension Notification.Name {
    static let remoteChangeReceived = Notification.Name("MifugoCare.remoteChangeReceived")
}


// Views/ContentView.swift

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var vm: AppViewModel

    private var unreadAlertCount: Int {
        vm.alerts.filter { !$0.isRead }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            // Demo banner — the one visual distinguisher
            if vm.isDemoMode {
                DemoModeBanner()
            }

            TabView(selection: $vm.selectedTab) {
                HomeView()
                    .tabItem { Label("Home", systemImage: "house.fill") }
                    .badge(unreadAlertCount > 0 ? unreadAlertCount : 0)
                    .tag(AppViewModel.Tab.home)

                DailyTasksView()
                    .tabItem { Label("Tasks", systemImage: "checkmark.circle.fill") }
                    .tag(AppViewModel.Tab.tasks)

                SuppliesView()
                    .tabItem { Label("Supplies", systemImage: "cart.fill") }
                    .badge(vm.lowStockSupplies.count > 0 ? vm.lowStockSupplies.count : 0)
                    .tag(AppViewModel.Tab.supplies)

                MonthlyOverviewView()
                    .tabItem { Label("Reports", systemImage: "chart.bar.fill") }
                    .tag(AppViewModel.Tab.reports)

                ProfileView()
                    .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
                    .tag(AppViewModel.Tab.profile)
            }
            .tint(Color("MifugoGreen"))
        }
    }
}

struct DemoModeBanner: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var showExitConfirm = false

    /// The banner returns to the existing real farm when there is one; only a
    /// first-time user goes through farm setup.
    private var realFarmName: String? { vm.farms.first?.name }
    private var exitButtonLabel: String {
        guard let name = realFarmName else { return "Start Real Farm" }
        return "Return to \(name)"
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "eye.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 1) {
                Text("Demo Mode")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Sample data — nothing is being saved")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.85))
            }

            Spacer()

            Button(exitButtonLabel) {
                showExitConfirm = true
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.18))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orange)
        .confirmationDialog(
            "Leave Demo Mode?",
            isPresented: $showExitConfirm,
            titleVisibility: .visible
        ) {
            Button(realFarmName == nil ? "Start My Real Farm" : "Return to My Farm") {
                vm.exitDemoToRealFarm()
            }
            Button("Stay in Demo", role: .cancel) { }
        } message: {
            Text(realFarmName == nil
                 ? "Your demo data will not carry over. You'll be taken back to set up your real farm."
                 : "Your demo data will not carry over. Your saved farm is waiting for you.")
        }
    }
}

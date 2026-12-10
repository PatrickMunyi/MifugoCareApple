// MifugoCare — ProfileView.swift
// User profile, farm statistics, account management
// Klaxon Digital · April 2026

import SwiftUI
import PhotosUI

struct ProfileView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var showSignOutAlert = false
    @State private var showDeleteAlert  = false
    @State private var showModeSwitchConfirmation = false

    /// Demo state is owned by `DataStore`/`AppViewModel`. Mirroring it in a
    /// local `@State` forced manual sync through three `onChange` handlers and
    /// let the two copies drift apart; read the single source of truth instead.
    private var localIsDemoMode: Bool { vm.isDemoMode }

    // Profile picture states
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var profileImage: Image?

    // Login
    @State private var showLogin = false

    // Farm management states
    @State private var showAddFarmSheet = false
    @State private var selectedFarm: MifugoFarm?

    // Edit profile states
    @State private var showEditProfileSheet = false
    @State private var editUserName = ""
    @State private var editUserPhone = ""

    // Accessibility states
    @ObservedObject private var accessibility = AccessibilityManager.shared
    @State private var showAccessibilitySettings = false

    private var totalMilk: Double {
        vm.milkRecords.reduce(0) { $0 + $1.volumeLitres }
    }
    private var completedTasks: Int {
        vm.tasks.filter { $0.status == .completed }.count
    }
    private var missedTasks: Int {
        vm.tasks.filter { $0.status == .missed }.count
    }

    // Dynamic font sizes based on multiplier
    private var dynamicTitleFont: Font {
        .system(size: 20 * accessibility.fontSizeMultiplier, weight: .semibold)
    }

    private var dynamicBodyFont: Font {
        .system(size: 17 * accessibility.fontSizeMultiplier, weight: .regular)
    }

    private var dynamicCaptionFont: Font {
        .system(size: 14 * accessibility.fontSizeMultiplier, weight: .regular)
    }

    // MARK: - Adaptive colours
    // Resolve high-contrast variants up-front as typed `Color` values. Writing
    // `accessibility.highContrastMode ? .white : Theme.x` inline dozens of times
    // makes Swift infer `Color` vs `ShapeStyle` for every branch of a huge view
    // expression, which is what pushes the type checker past its time limit.

    private var isHighContrast: Bool { accessibility.highContrastMode }

    private var primaryText: Color { isHighContrast ? .white : Theme.primaryText }
    private var secondaryText: Color { isHighContrast ? .white.opacity(0.9) : Theme.secondaryText }
    private var mutedText: Color { isHighContrast ? .white.opacity(0.8) : Theme.secondaryText }

    private func accent(_ color: Color) -> Color { isHighContrast ? .white : color }

    // MARK: - Mode Sections

    @ViewBuilder
    private var demoModeSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "eye.fill")
                        .font(.subheadline)
                        .foregroundStyle(Theme.amber)
                    Text("You're in Demo Mode")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.secondaryText)
                }

                Button {
                    showModeSwitchConfirmation = true
                } label: {
                    demoModeCard
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 6)
            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            .listRowBackground(Color.clear)
        }
    }

    @ViewBuilder
    private var demoModeCard: some View {
        HStack(spacing: 16) {
            Image(systemName: demoCardIcon)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.18))
                .clipShape(RoundedRectangle(
                    cornerRadius: Theme.Radius.concentric(
                        outer: Theme.Radius.lg,
                        inset: Theme.Spacing.lg,
                        minimum: Theme.Radius.sm
                    ),
                    style: .continuous
                ))

            VStack(alignment: .leading, spacing: 2) {
                Text(goLiveTitle)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(goLiveSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }

            Spacer()

            Image(systemName: "arrow.right")
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
        }
        .padding(18)
        .background(demoCardGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: Theme.green.opacity(0.25), radius: 8, y: 4)
    }
    // MARK: - Backup Section

    @ViewBuilder
    private var backupSection: some View {
        Section {
            if vm.isAuthenticated {
                backupEnabledRow
                backupDisableButton
            } else {
                backupEnableButton
            }
        } header: {
            Text("Backup")
                .font(dynamicBodyFont)
        } footer: {
            Text("Your farm data stays on this device by default. Backup is optional.")
                .font(dynamicCaptionFont)
                .foregroundStyle(Theme.secondaryText)
        }
    }

    @ViewBuilder
    private var backupEnabledRow: some View {
        LabeledContent {
            Text("Enabled")
                .foregroundStyle(Theme.green)
                .font(dynamicBodyFont)
        } label: {
            Label("iCloud Backup", systemImage: "icloud")
                .font(dynamicBodyFont)
        }
    }

    @ViewBuilder
    private var backupDisableButton: some View {
        Button(role: .destructive) {
            vm.signOut()
        } label: {
            Label("Disable Backup", systemImage: "icloud.slash")
                .font(dynamicBodyFont)
                .foregroundStyle(Theme.red)
        }
    }

    @ViewBuilder
    private var backupEnableButton: some View {
        Button {
            showLogin = true
        } label: {
            HStack {
                Image(systemName: "icloud")
                    .foregroundStyle(Theme.green)
                    .frame(width: 30)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Enable iCloud Backup")
                        .font(dynamicBodyFont)
                        .foregroundStyle(Theme.primaryText)
                    Text("Back up your farm records and sync across devices.")
                        .font(dynamicCaptionFont)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .buttonStyle(.plain)
    }
    private var demoCardIcon: String {
        realFarmName != nil ? "arrow.uturn.backward.circle.fill" : "sparkles"
    }

    private var demoCardGradient: LinearGradient {
        LinearGradient(
            colors: [Theme.green, Theme.green.opacity(0.78)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    // MARK: - App Info Section

    @ViewBuilder
    private var appInfoSection: some View {
        Section {
            appInfoRows
        } header: {
            Text("App Info")
                .font(dynamicBodyFont)
                .foregroundStyle(accessibility.highContrastMode ? .white : Theme.primaryText)
        }
    }

    @ViewBuilder
    private var appInfoRows: some View {
        appInfoRow("Version", value: "1.2", systemImage: "info.circle")
        appInfoRow("Package", value: "com.klaxondigital.mifugocare",
                   systemImage: "shippingbox", compactValue: true)
        appInfoRow("Developer", value: "Klaxon Digital", systemImage: "person.text.rectangle")
        appInfoRow("Region", value: "Nairobi, Kenya", systemImage: "globe.africa")

        Link(destination: URL(string: "https://shop.mifugodigital.co.ke")!) {
            Label("Reorder Supplies", systemImage: "cart.badge.plus")
                .font(dynamicBodyFont)
                .foregroundStyle(accent(Theme.green))
        }
    }

    private func appInfoRow(
        _ title: String,
        value: String,
        systemImage: String,
        compactValue: Bool = false
    ) -> some View {
        LabeledContent {
            Text(value)
                .font(compactValue ? dynamicCaptionFont : dynamicBodyFont)
                .foregroundStyle(secondaryText)
        } label: {
            Label(title, systemImage: systemImage)
                .font(dynamicBodyFont)
                .foregroundStyle(primaryText)
        }
    }
    @ViewBuilder
    private var liveModePreviewSection: some View {
        Section {
            Button {
                showModeSwitchConfirmation = true
            } label: {
                HStack {
                    Image(systemName: "eye")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .frame(width: 24)
                    Text("Preview Demo Farm")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        } footer: {
            Text("Demo mode shows sample data. Your farm records are not affected.")
                .font(dynamicCaptionFont)
                .foregroundStyle(Theme.secondaryText)
        }
    }
    // MARK: - Extracted sections
    // Splitting the List body into small `some View` properties keeps every
    // expression well under the type checker's complexity budget.

    @ViewBuilder
    private var accessibilityBannerSection: some View {
        Section {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: "accessibility")
                    .font(.title2)
                    .foregroundStyle(accent(Theme.blue))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Accessibility Mode Active")
                        .font(Theme.Font.subheadline.weight(.semibold))
                    Text("Tap to adjust font size and contrast")
                        .font(Theme.Font.caption)
                        .foregroundStyle(mutedText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(mutedText)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                showAccessibilitySettings = true
            }
        }
        .listRowBackground(Theme.blue.opacity(0.1))
    }

    @ViewBuilder
    private var userCardSection: some View {
        Section {
            HStack(spacing: Theme.Spacing.lg) {
                profileAvatar

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    HStack {
                        Text(vm.userName.isEmpty ? "Farmer" : vm.userName)
                            .font(dynamicTitleFont)
                            .foregroundStyle(primaryText)

                        Button {
                            editUserName = vm.userName
                            editUserPhone = vm.userPhone
                            showEditProfileSheet = true
                        } label: {
                            Image(systemName: "pencil.circle")
                                .foregroundStyle(accent(Theme.green))
                                .font(.system(size: 22 * accessibility.fontSizeMultiplier))
                        }
                        .buttonStyle(.plain)
                    }

                    Text(vm.userEmail)
                        .font(dynamicBodyFont)
                        .foregroundStyle(secondaryText)

                    if !vm.userPhone.isEmpty {
                        Label(vm.userPhone, systemImage: "phone.fill")
                            .font(dynamicCaptionFont)
                            .foregroundStyle(secondaryText)
                    }

                    authBadge
                }
            }
            .padding(.vertical, Theme.Spacing.sm)
        }
    }

    @ViewBuilder
    private var profileAvatar: some View {
        ZStack(alignment: .bottomTrailing) {
            if let profileImage = profileImage {
                profileImage
                    .resizable()
                    .scaledToFill()
                    .frame(width: avatarSize, height: avatarSize)
                    .clipShape(Circle())
                    .overlay(
                        Circle().strokeBorder(accent(Theme.green), lineWidth: 3)
                    )
            } else {
                ZStack {
                    Circle()
                        .fill(isHighContrast ? Color.gray.opacity(0.3) : Color(.systemGray6))
                        .overlay(
                            Circle().strokeBorder(accent(Theme.green), lineWidth: 3)
                        )
                        .frame(width: avatarSize, height: avatarSize)
                    Text(initials)
                        .font(.system(size: 24 * accessibility.fontSizeMultiplier, weight: .semibold))
                        .foregroundStyle(accent(Theme.green))
                }
            }

            PhotosPicker(selection: $selectedPhotoItem,
                         matching: .images,
                         photoLibrary: .shared()) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 14 * accessibility.fontSizeMultiplier))
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(isHighContrast ? Color.blue : Theme.green)
                    .clipShape(Circle())
                    .overlay(
                        Circle().strokeBorder(.white, lineWidth: 2)
                    )
            }
            .offset(x: 6, y: 6)
        }
    }

    private var avatarSize: CGFloat {
        Theme.Avatar.sizeLg * accessibility.fontSizeMultiplier
    }

    @ViewBuilder
    private var farmsSection: some View {
        Section {
            ForEach(vm.farms) { farm in
                FarmRow(
                    farm: farm,
                    highContrastMode: isHighContrast,
                    fontSizeMultiplier: accessibility.fontSizeMultiplier
                ) {
                    selectedFarm = farm
                }
            }
            .onDelete { indexSet in
                indexSet.forEach { index in
                    vm.deleteFarm(vm.farms[index])
                }
            }

            // Single-farm product: the Add button only appears when there is no
            // real farm yet. Otherwise it silently renamed/refused and left a
            // duplicate behind.
            if vm.farms.isEmpty {
                Button {
                    showAddFarmSheet = true
                } label: {
                    Label("Add Farm", systemImage: "plus.circle.fill")
                        .foregroundStyle(accent(Theme.green))
                        .font(dynamicBodyFont)
                }
                .buttonStyle(.plain)
            }
        } header: {
            HStack {
                Text("My Farms")
                    .font(dynamicBodyFont)
                    .foregroundStyle(primaryText)
                Spacer()
                Text("\(vm.farms.count)")
                    .font(dynamicCaptionFont)
                    .foregroundStyle(mutedText)
            }
        } footer: {
            if vm.farms.isEmpty {
                Text("Add your first farm to start tracking livestock and activities.")
                    .font(dynamicCaptionFont)
                    .foregroundStyle(mutedText)
            } else {
                Text("MifugoCare currently supports one real farm per profile. Multiple farms — and farm location consent — are coming soon.")
                    .font(dynamicCaptionFont)
                    .foregroundStyle(mutedText)
            }
        }
    }

    @ViewBuilder
    private var accessibilitySettingsSection: some View {
        Section {
            Button {
                showAccessibilitySettings = true
            } label: {
                HStack {
                    Image(systemName: "accessibility")
                        .font(.title2)
                        .foregroundStyle(accent(Theme.blue))
                        .frame(width: 30)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Accessibility Settings")
                            .font(dynamicBodyFont)
                            .foregroundStyle(primaryText)
                        Text("Adjust font size, contrast, and motion")
                            .font(dynamicCaptionFont)
                            .foregroundStyle(mutedText)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(secondaryText)
                }
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var accountActionsSection: some View {
        Section {
            Button {
                showSignOutAlert = true
            } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(dynamicBodyFont)
                    .foregroundStyle(accent(Theme.amber))
            }
            .buttonStyle(.plain)

            Button(role: .destructive) {
                showDeleteAlert = true
            } label: {
                Label("Delete Account", systemImage: "person.crop.circle.badge.minus")
                    .font(dynamicBodyFont)
                    .foregroundStyle(accent(Theme.red))
            }
            .buttonStyle(.plain)
        }
    }

    var body: some View {
        NavigationStack {
            profileContent
        }
    }

    /// Presentation/lifecycle modifiers are applied to an already-erased
    /// `some View`. Applying them directly to the multi-section `List` made the
    /// compiler solve one enormous expression; this boundary keeps each half
    /// small enough to type-check quickly.
    private var profileContent: some View {
        profileList
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showAccessibilitySettings) {
                AccessibilitySettingsSheet(
                    fontSizeMultiplier: $accessibility.fontSizeMultiplier,
                    highContrastMode: $accessibility.highContrastMode,
                    reduceMotion: $accessibility.reduceMotion,
                    voiceOverHaptics: $accessibility.voiceOverHaptics
                )
            }
            .alert("Sign Out", isPresented: $showSignOutAlert) {
                Button("Sign Out", role: .destructive) { vm.signOut() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You will need to sign in again to access your farm data.")
            }
            .alert("Delete Account", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) { vm.signOut() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will sign you out. Your farm data remains on-device. This action cannot be undone.")
            }
            .sheet(isPresented: $showAddFarmSheet) {
                AddFarmSheet(vm: vm,
                             highContrastMode: accessibility.highContrastMode)
            }
            .sheet(item: $selectedFarm) { farm in
                EditFarmSheet(vm: vm, farm: farm, highContrastMode: accessibility.highContrastMode)
            }
            .sheet(isPresented: $showEditProfileSheet) {
                EditProfileSheet(vm: vm, userName: $editUserName, userPhone: $editUserPhone, highContrastMode: accessibility.highContrastMode)
            }
            .sheet(isPresented: $showLogin) {
                WelcomeView()
                    .environmentObject(vm)
            }
            .confirmationDialog(
                goLiveDialogTitle,
                isPresented: $showModeSwitchConfirmation,
                titleVisibility: .visible
            ) {
                Button(modeSwitchButtonLabel) { performModeSwitch() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text(goLiveDialogMessage)
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task { await importProfilePhoto(from: newItem) }
            }
            .onAppear {
                loadProfileImage()
            }
    }

    private var profileList: some View {
        List {
            // ── Mode Section ──
            if localIsDemoMode {
                demoModeSection
            }

            // Accessibility banner (shown only while accessibility aids are active)
            if accessibility.fontSizeMultiplier > 1.0 || isHighContrast {
                accessibilityBannerSection
            }

            // ── User card with photo upload ────────────────
            userCardSection

            // ── Rewards (badges + Sifa balance) ────────────
            RewardsProfileSection()

            // ── Farms Section ──────────────────────────────
            // Demo mode is isolated: never expose (or let the user mutate) the
            // real farm list while previewing sample data.
            if !localIsDemoMode {
                farmsSection
            }

            // ── Farm statistics ──────────────────────────
            farmStatsSection

            // ── Backup Section ─────────────────────────────
            if !localIsDemoMode {
                backupSection
            }

            // ── Accessibility Settings Section ──────────────────
            accessibilitySettingsSection

            // ── App info ─────────────────────────────────
            appInfoSection

            // ── Account actions ──────────────────────────
            accountActionsSection

            // ── Preview Demo Farm (live mode only) ─────────────
            if !localIsDemoMode {
                liveModePreviewSection
            }
        }
    }
    // MARK: - Farm Statistics Section

    @ViewBuilder
    private var farmStatsSection: some View {
        Section {
            farmStatsRows
        } header: {
            Text("Farm Statistics")
                .font(dynamicBodyFont)
                .foregroundStyle(primaryText)
        }
    }

    @ViewBuilder
    private var farmStatsRows: some View {
        let hc = accessibility.highContrastMode
        let fm = accessibility.fontSizeMultiplier

        // StatRow already switches its tint to white in high-contrast mode, so
        // pass the semantic colour and let the row decide — no nested ternaries.
        StatRow(icon: "hare.fill",
                color: Theme.green,
                label: "Animals",
                value: "\(vm.animals.count)",
                fontSizeMultiplier: fm,
                highContrastMode: hc)
        StatRow(icon: "hare",
                color: Theme.blue,
                label: "Active Animals",
                value: "\(vm.activeAnimals.count)",
                fontSizeMultiplier: fm,
                highContrastMode: hc)
        StatRow(icon: "checkmark.circle.fill",
                color: Theme.green,
                label: "Tasks Completed",
                value: "\(completedTasks)",
                fontSizeMultiplier: fm,
                highContrastMode: hc)
        StatRow(icon: "xmark.circle.fill",
                color: Theme.red,
                label: "Tasks Missed",
                value: "\(missedTasks)",
                fontSizeMultiplier: fm,
                highContrastMode: hc)
        StatRow(icon: "drop.fill",
                color: Theme.blue,
                label: "Total Milk (L)",
                value: String(format: "%.1f", totalMilk),
                fontSizeMultiplier: fm,
                highContrastMode: hc)
        StatRow(icon: "cart.fill",
                color: Theme.amber,
                label: "Supplies",
                value: "\(vm.supplies.count)",
                fontSizeMultiplier: fm,
                highContrastMode: hc)
        StatRow(icon: "exclamationmark.triangle.fill",
                color: Theme.amber,
                label: "Low Stock Items",
                value: "\(vm.lowStockSupplies.count)",
                fontSizeMultiplier: fm,
                highContrastMode: hc)
    }
    // MARK: - Mode Switch Copy

    private var realFarmName: String? {
        DataStore.shared.loadFarms().first?.name
    }

    private var goLiveTitle: String {
        if !localIsDemoMode { return "Return to Demo" }
        if let name = realFarmName { return "Return to \(name)" }
        return "Go Live"
    }

    private var goLiveSubtitle: String {
        if !localIsDemoMode { return "Preview the sample farm" }
        if realFarmName != nil { return "Your farm is waiting for you" }
        return "Step into your real farm"
    }

    private var goLiveDialogTitle: String {
        if !localIsDemoMode { return "Preview Demo Farm?" }
        if let name = realFarmName { return "Return to \(name)?" }
        return "Ready to go live?"
    }

    private var goLiveButtonLabel: String {
        if let name = realFarmName { return "Return to \(name)" }
        return "Go Live"
    }

    private var goLiveDialogMessage: String {
        if !localIsDemoMode {
            return "Your farm data stays saved. You can return to it anytime."
        }
        if realFarmName != nil {
            return "Your farm data is preserved exactly as you left it."
        }
        return "Your demo data stays saved. Your real farm begins fresh."
    }

    // MARK: - Helpers

    private var initials: String {
        let parts = vm.userName.split(separator: " ")
        if parts.count >= 2 {
            return String(parts[0].first ?? "M") + String(parts[1].first ?? "C")
        }
        return String(vm.userName.prefix(2)).uppercased()
    }

    // MARK: - Mode switching

    private var modeSwitchButtonLabel: String {
        localIsDemoMode ? goLiveButtonLabel : "Preview Demo Farm"
    }

    private func performModeSwitch() {
        if localIsDemoMode {
            // Leaving demo for the real farm: success notification.
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.easeInOut(duration: 0.35)) {
                vm.returnToLiveFarm()
            }
        } else {
            // Entering the demo: a light impact, not a notification feedback
            // type (UINotificationFeedbackGenerator only has success/warning/error).
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.easeInOut(duration: 0.35)) {
                vm.returnToDemoMode()
            }
        }
    }

    // MARK: - Item pickup helpers

    private func importProfilePhoto(from item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data) else { return }
        profileImage = Image(uiImage: uiImage)
        vm.saveProfileImage(data)
    }

    private func loadProfileImage() {
        if let imageData = vm.profileImageData,
           let uiImage = UIImage(data: imageData) {
            profileImage = Image(uiImage: uiImage)
        }
    }

    @ViewBuilder
    private var authBadge: some View {
        switch vm.authMethod {
        case "Apple":
            authBadgeLabel("Apple ID", systemImage: "applelogo")
        case "Google":
            authBadgeLabel("Google", systemImage: "globe")
        default:
            authBadgeLabel("Email", systemImage: "envelope.fill")
        }
    }

    private func authBadgeLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 12 * accessibility.fontSizeMultiplier))
            Text(title)
                .font(.system(size: 13 * accessibility.fontSizeMultiplier, weight: .medium))
        }
        .foregroundStyle(secondaryText)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isHighContrast ? Color.gray.opacity(0.3) : Color(.systemGray6))
        .clipShape(Capsule())
    }
}

// MARK: - Accessibility Settings Sheet

struct AccessibilitySettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var fontSizeMultiplier: Double
    @Binding var highContrastMode: Bool
    @Binding var reduceMotion: Bool
    @Binding var voiceOverHaptics: Bool

    private let fontSizeOptions: [(String, Double)] = [
        ("Small", 0.85),
        ("Standard", 1.0),
        ("Large", 1.2),
        ("Extra Large", 1.4),
        ("Huge", 1.6)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Font Size")
                            .font(.headline)

                        Picker("Font Size", selection: $fontSizeMultiplier) {
                            ForEach(fontSizeOptions, id: \.1) { option in
                                Text(option.0).tag(option.1)
                            }
                        }
                        .pickerStyle(.segmented)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Preview Text")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("The quick brown fox jumps over the lazy dog.")
                                .font(.system(size: 17 * fontSizeMultiplier))
                            Text("Farm statistics and animal records")
                                .font(.system(size: 14 * fontSizeMultiplier))
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Display Settings")
                }

                Section {
                    Toggle(isOn: $highContrastMode) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("High Contrast Mode", systemImage: "circle.righthalf.filled")
                                .font(.body)
                            Text("Increases contrast for better readability")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)

                    Toggle(isOn: $reduceMotion) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Reduce Motion", systemImage: "figure.walk.motion")
                                .font(.body)
                            Text("Minimizes animations and transitions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)

                    Toggle(isOn: $voiceOverHaptics) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("VoiceOver Haptics", systemImage: "waveform")
                                .font(.body)
                            Text("Vibrations for VoiceOver interactions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                } header: {
                    Text("Accessibility Features")
                } footer: {
                    Text("These settings help make MifugoCare easier to use for everyone.")
                        .font(.caption)
                }

                Section {
                    Button("Reset to Defaults") {
                        withAnimation {
                            fontSizeMultiplier = 1.0
                            highContrastMode = false
                            reduceMotion = false
                            voiceOverHaptics = true
                        }
                    }
                    .foregroundStyle(Theme.blue)
                }
            }
            .navigationTitle("Accessibility")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.green)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - FarmRow

struct FarmRow: View {
    let farm: MifugoFarm
    let highContrastMode: Bool
    let fontSizeMultiplier: Double
    let onEdit: () -> Void

    private var dynamicBodyFont: Font {
        .system(size: 17 * fontSizeMultiplier, weight: .regular)
    }

    private var dynamicCaptionFont: Font {
        .system(size: 14 * fontSizeMultiplier, weight: .regular)
    }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: "building.2.fill")
                .foregroundStyle(highContrastMode ? .white : Theme.green)
                .frame(width: Theme.IconSize.lg)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(farm.name)
                    .font(dynamicBodyFont)
                    .foregroundStyle(highContrastMode ? .white : Theme.primaryText)

                if !farm.ownerName.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 10 * fontSizeMultiplier))
                            .foregroundStyle(highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                        Text(farm.ownerName)
                            .font(dynamicCaptionFont)
                            .foregroundStyle(highContrastMode ? .white.opacity(0.8) : Theme.secondaryText)
                    }
                }
            }

            Spacer()

            Button(action: onEdit) {
                Image(systemName: "pencil.circle")
                    .foregroundStyle(highContrastMode ? .white : Theme.green)
                    .font(.system(size: 22 * fontSizeMultiplier))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, Theme.Spacing.xs)
    }
}

// MARK: - AddFarmSheet

struct AddFarmSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: AppViewModel
    var highContrastMode: Bool = false
    @State private var farmName: String = ""
    @State private var ownerName: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Farm Name", text: $farmName)
                        .textInputAutocapitalization(.words)

                    TextField("Owner Name (optional)", text: $ownerName)
                        .textInputAutocapitalization(.words)
                } header: {
                    Text("Farm Details")
                        .foregroundStyle(highContrastMode ? .white : Theme.primaryText)
                }
            }
            .navigationTitle("Add Farm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(highContrastMode ? .white : Theme.secondaryText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let farm = MifugoFarm(name: farmName, ownerName: ownerName)
                        vm.addFarm(farm)
                        farmName = ""
                        ownerName = ""
                        dismiss()
                    }
                    .disabled(farmName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .foregroundStyle(farmName.trimmingCharacters(in: .whitespaces).isEmpty
                                     ? Color.gray
                                     : (highContrastMode ? .white : Theme.green))
                }
            }
        }
    }
}

// MARK: - EditFarmSheet

struct EditFarmSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: AppViewModel
    let farm: MifugoFarm
    var highContrastMode: Bool = false
    @State private var farmName: String
    @State private var ownerName: String

    init(vm: AppViewModel, farm: MifugoFarm, highContrastMode: Bool = false) {
        self.vm = vm
        self.farm = farm
        self.highContrastMode = highContrastMode
        _farmName  = State(initialValue: farm.name)
        _ownerName = State(initialValue: farm.ownerName)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Farm Name", text: $farmName)
                        .textInputAutocapitalization(.words)

                    TextField("Owner Name", text: $ownerName)
                        .textInputAutocapitalization(.words)
                } header: {
                    Text("Farm Details")
                        .foregroundStyle(highContrastMode ? .white : Theme.primaryText)
                }

                Section {
                    Button(role: .destructive) {
                        vm.deleteFarm(farm)
                        dismiss()
                    } label: {
                        Label("Delete Farm", systemImage: "trash")
                            .foregroundStyle(highContrastMode ? .white : Theme.red)
                    }
                }
            }
            .navigationTitle("Edit Farm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(highContrastMode ? .white : Theme.secondaryText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = farm
                        updated.name = farmName
                        updated.ownerName = ownerName
                        updated.modifiedAt = Date()
                        vm.updateFarm(updated)
                        dismiss()
                    }
                    .disabled(farmName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .foregroundStyle(farmName.trimmingCharacters(in: .whitespaces).isEmpty
                                     ? Color.gray
                                     : (highContrastMode ? .white : Theme.green))
                }
            }
        }
    }
}

// MARK: - StatRow

struct StatRow: View {
    let icon: String
    let color: Color
    let label: String
    let value: String
    let fontSizeMultiplier: Double
    let highContrastMode: Bool

    private var dynamicBodyFont: Font {
        .system(size: 17 * fontSizeMultiplier, weight: .regular)
    }

    private var dynamicStatFont: Font {
        .system(size: 17 * fontSizeMultiplier, weight: .medium, design: .monospaced)
    }

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(highContrastMode ? .white : color)
                .frame(width: Theme.IconSize.lg * fontSizeMultiplier)

            Text(label)
                .foregroundStyle(highContrastMode ? .white : Theme.primaryText)
                .font(dynamicBodyFont)

            Spacer()

            Text(value)
                .foregroundStyle(highContrastMode ? .white.opacity(0.9) : Theme.secondaryText)
                .font(dynamicStatFont)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - EditProfileSheet

struct EditProfileSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: AppViewModel
    @Binding var userName: String
    @Binding var userPhone: String
    var highContrastMode: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Full Name", text: $userName)
                        .textInputAutocapitalization(.words)

                    TextField("Phone Number", text: $userPhone)
                        .keyboardType(.phonePad)
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("Personal Information")
                        .foregroundStyle(highContrastMode ? .white : Theme.primaryText)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(highContrastMode ? .white : Theme.secondaryText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        vm.updateUserProfile(name: userName, phone: userPhone)
                        dismiss()
                    }
                    .disabled(userName.isEmpty)
                    .foregroundStyle(userName.isEmpty ? Color.gray : (highContrastMode ? .white : Theme.green))
                }
            }
        }
    }
}

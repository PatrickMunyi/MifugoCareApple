// MifugoCare — OnboardingViews.swift
// v3.4 practice-ground onboarding: welcome, animal, activity, size band,
// anchor intent, demo intro, commercial fallback, loop and readiness.
// Klaxon Digital · December 2026

import SwiftUI

struct OnboardingRootView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    var body: some View {
        switch coordinator.step {
        case .welcome:            OnboardingWelcomeView()
        case .animal:             AnimalSelectionView()
        case .activity:           ActivitySelectionView()
        case .sizeBand:           SizeBandView()
        case .anchorIntent:       AnchorIntentView()
        case .demoIntro:          DemoIntroView()
        case .demo:               PracticeGroundView()
        case .loop:               LoopView()
        case .readiness:          ReadinessView()
        case .prerequisites:      PrerequisitesView()
        case .transition:         TransitionView()
        case .commercialFallback: CommercialFallbackView()
        case .completed:          EmptyView()
        }
    }
}

// MARK: - Progress

enum OnboardingProgress {
    static func percent(step: OnboardingStep, selections: OnboardingSelections) -> Int {
        switch step {
        case .welcome, .animal, .activity, .sizeBand, .anchorIntent:
            return 0
        case .demoIntro:
            return 5
        case .demo:
            let completed = selections.completedPractices
            if let last = PracticeID.allCases.last(where: { completed.contains($0) }) {
                return last.progressPercent
            }
            return 10
        case .loop:          return 90
        case .readiness:     return 95
        case .prerequisites: return 97
        case .transition:    return 100
        case .commercialFallback: return 5
        case .completed:     return 100
        }
    }
}

struct OnboardingProgressBar: View {
    let percent: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.green.opacity(0.15))
                    Capsule()
                        .fill(Theme.green)
                        .frame(width: max(6, geo.size.width * CGFloat(percent) / 100))
                }
            }
            .frame(height: 8)

            Text("\(percent)% of the practice ground")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Onboarding progress")
        .accessibilityValue("\(percent) percent")
    }
}

struct OnboardingPage<Content: View>: View {
    let title: String
    let subtitle: String?
    let percent: Int
    let onBack: (() -> Void)?
    let content: Content

    init(
        title: String,
        subtitle: String? = nil,
        percent: Int,
        onBack: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.percent = percent
        self.onBack = onBack
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                OnboardingProgressBar(percent: percent)
                    .padding(.top, 18)

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 27, weight: .bold))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                content
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.groupedBackground)
        .safeAreaInset(edge: .bottom) {
            if let onBack {
                Button(action: onBack) {
                    Text("Back")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(Theme.secondaryText)
                }
                .background(Theme.groupedBackground)
            }
        }
        .appAccessible()
    }
}

// MARK: - Welcome

struct OnboardingWelcomeView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            HStack(spacing: 6) {
                ForEach(FarmerSpecies.allCases) { species in
                    Text(species.emoji)
                        .font(.system(size: 34))
                        .accessibilityHidden(true)
                }
            }
            .padding(.bottom, 22)

            Image("MifugoIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)

            Text("MifugoCare")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .padding(.top, 16)

            Text("Start keeping records. Start earning more.")
                .font(.system(size: 17))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 6)

            Text("A practice ground for small-scale and upcoming farmers.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 12)

            Spacer()

            Button {
                coordinator.getStarted()
            } label: {
                Text("Get Started").frame(maxWidth: .infinity)
            }
            .accessibleButton()
            .padding(.horizontal, 24)
            .padding(.bottom, 36)
        }
        .background(Theme.groupedBackground)
        .appAccessible()
    }
}

// MARK: - Animal

struct AnimalSelectionView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    private let secondary: [(String, String)] = [
        ("🦆", "Duck"), ("🦃", "Turkey"), ("🐇", "Rabbit"),
        ("🫏", "Donkey"), ("🐪", "Camel"), ("🐟", "Fish"),
        ("🐝", "Bees"), ("🦅", "Quail"), ("🦚", "Guinea fowl")
    ]

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        OnboardingPage(
            title: "Which animal do you keep?",
            subtitle: "Pick the animal you want to practise with. You can add others later.",
            percent: 0,
            onBack: nil
        ) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(FarmerSpecies.allCases) { species in
                    Button {
                        coordinator.selectSpecies(species)
                    } label: {
                        VStack(spacing: 8) {
                            Text(species.emoji).font(.system(size: 42))
                            Text(species.displayName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.primaryText)
                            Text(species.swahiliName)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Theme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                                .stroke(Theme.green.opacity(0.25), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(species.displayName), \(species.swahiliName)")
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("More animals")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.primaryText)
                Text("Coming soon — pick one of the five above for now.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                    ForEach(secondary, id: \.1) { item in
                        HStack(spacing: 5) {
                            Text(item.0).font(.system(size: 16))
                            Text(item.1)
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity)
                        .background(Theme.elevatedBackground)
                        .clipShape(Capsule())
                        .opacity(0.65)
                    }
                }
            }
            .padding(.top, 8)
        }
    }
}

// MARK: - Activity

struct ActivitySelectionView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    private var species: FarmerSpecies { coordinator.selections.species ?? .cattle }

    var body: some View {
        OnboardingPage(
            title: "What do you keep them for?",
            subtitle: "This shapes the tasks and records in your practice farm.",
            percent: 0,
            onBack: { coordinator.backToAnimal() }
        ) {
            HStack(spacing: 10) {
                Text(species.emoji).font(.system(size: 30))
                VStack(alignment: .leading, spacing: 2) {
                    Text(species.displayName)
                        .font(.system(size: 17, weight: .semibold))
                    Text(species.swahiliName)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))

            ForEach(species.activities) { activity in
                Button {
                    coordinator.selectActivity(activity)
                } label: {
                    HStack(spacing: 14) {
                        Text(activity.emoji).font(.system(size: 30))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(activity.displayName)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.primaryText)
                            Text(activity.swahiliName)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.secondaryText)
                            Text(activity.detail)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.secondaryText)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    }
                    .padding(16)
                    .background(Theme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Size band

struct SizeBandView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared
    @State private var count: Int = 3
    @FocusState private var countFocused: Bool

    private var species: FarmerSpecies { coordinator.selections.species ?? .cattle }
    private var selectedBand: SizeBand { coordinator.selections.band ?? .small }

    var body: some View {
        OnboardingPage(
            title: "How many \(species.displayName.lowercased())?",
            subtitle: "We'll preload a farm of the right size. You can change this later.",
            percent: 0,
            onBack: { coordinator.backToActivity() }
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Button {
                        count = max(1, count - 1)
                        coordinator.setAnimalCount(count)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(Theme.green)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Decrease count")

                    TextField("Number", value: $count, format: .number)
                        .keyboardType(.numberPad)
                        .focused($countFocused)
                        .multilineTextAlignment(.center)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .frame(width: 110)
                        .padding(.vertical, 8)
                        .background(Theme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                        .onChange(of: count) { _, newValue in
                            coordinator.setAnimalCount(max(1, newValue))
                        }

                    Button {
                        count += 1
                        coordinator.setAnimalCount(count)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(Theme.green)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Increase count")

                    Spacer()
                }

                HStack(spacing: 4) {
                    ForEach(0..<min(5, max(1, count / 2)), id: \.self) { _ in
                        Text(species.emoji).font(.system(size: 20))
                    }
                    if count > 10 {
                        Text("+\(count - 10)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .accessibilityHidden(true)
            }
            .padding(.bottom, 4)

            ForEach(SizeBand.allCases) { band in
                Button {
                    count = band.seedCount(for: species)
                    coordinator.setBand(band)
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: selectedBand == band ? "largecircle.fill.circle" : "circle")
                            .font(.system(size: 20))
                            .foregroundStyle(selectedBand == band ? Theme.green : Theme.secondaryText)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(band.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.primaryText)
                            Text(band.subtitle)
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.secondaryText)
                            Text(band.detail)
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(Theme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if selectedBand == .commercial {
                Label("We'll load a medium farm as a fallback.", systemImage: "info.circle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.amber)
            }

            Button {
                if coordinator.selections.band == nil {
                    coordinator.setAnimalCount(max(1, count))
                }
                coordinator.confirmBand()
            } label: {
                Text("Continue").frame(maxWidth: .infinity)
            }
            .accessibleButton()
            .padding(.top, 6)
        }
        .onAppear {
            count = selectedBand.seedCount(for: species)
        }
    }
}

// MARK: - Anchor intent

struct AnchorIntentView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    var body: some View {
        OnboardingPage(
            title: "What would make this worth it?",
            subtitle: "One honest answer. We'll show you that part first.",
            percent: 0,
            onBack: { coordinator.backToBand() }
        ) {
            ForEach(AnchorIntent.allCases) { intent in
                Button {
                    coordinator.selectAnchor(intent)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: intent.icon)
                            .font(.system(size: 22))
                            .foregroundStyle(Theme.green)
                            .frame(width: 32)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(intent.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.primaryText)
                            Text(intent.subtitle)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.secondaryText)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    }
                    .padding(16)
                    .background(Theme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Demo intro

struct DemoIntroView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    private var species: FarmerSpecies { coordinator.selections.species ?? .cattle }
    private var activity: FarmerActivity { coordinator.selections.activity ?? .dairy }
    private var cycle: (current: Int, total: Int) { species.demoCycle(for: activity) }

    var body: some View {
        OnboardingPage(
            title: "Your practice ground is ready",
            subtitle: "A sample \(species.displayName.lowercased()) farm on day \(cycle.current) of \(cycle.total). Nothing you do here is saved to a real farm.",
            percent: 5,
            onBack: { coordinator.backToAnchor() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Text(species.emoji).font(.system(size: 34))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(species.displayName) · \(activity.displayName)")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Day \(cycle.current) of \(cycle.total) · \(coordinator.selections.band?.title ?? "Small-scale")")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))

                ForEach(PracticeID.allCases) { practice in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: practice.icon)
                            .font(.system(size: 18))
                            .foregroundStyle(Theme.green)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(practice.title)
                                .font(.system(size: 15, weight: .semibold))
                            Text(practice.subtitle)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        Spacer()
                        Text(practice.badge.swahiliName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }

                Label("About 12 minutes. You can stop and come back.", systemImage: "clock")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)

                Button {
                    coordinator.beginDemo()
                } label: {
                    Text("Open the practice ground").frame(maxWidth: .infinity)
                }
                .accessibleButton()
                .padding(.top, 4)
            }
        }
    }
}

// MARK: - Commercial fallback

struct CommercialFallbackView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    private var species: FarmerSpecies { coordinator.selections.species ?? .cattle }
    private var activity: FarmerActivity { coordinator.selections.activity ?? .dairy }

    var body: some View {
        OnboardingPage(
            title: "We've loaded a medium farm for you",
            subtitle: "This medium farm shows everything MifugoCare can do. Explore it, practise with it, and see how it works.",
            percent: 5,
            onBack: { coordinator.backToBand() }
        ) {
            HStack(spacing: 12) {
                Text(species.emoji).font(.system(size: 40))
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(species.displayName) · \(activity.displayName)")
                        .font(.system(size: 16, weight: .semibold))
                    Text("Medium farm sample")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
            }
            .padding(16)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))

            Text("If you'd like to see MifugoCare set up for your commercial farm, we'd be glad to help.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondaryText)

            Button {
                coordinator.exploreCommercialFarm()
            } label: {
                Text("Explore the medium farm").frame(maxWidth: .infinity)
            }
            .accessibleButton()

            Link(destination: URL(string: "mailto:hello@klaxondigital.co.ke?subject=MifugoCare%20commercial%20farm")!) {
                HStack {
                    Image(systemName: "envelope.fill")
                    Text("Contact us")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.green)
                .padding(14)
                .background(Theme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            }
        }
    }
}

// MARK: - Loop

struct LoopView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared
    @ObservedObject private var rewards = RewardsStore.shared

    var body: some View {
        OnboardingPage(
            title: "You've done four things. Here's how they connect.",
            percent: 90
        ) {
            VStack(alignment: .leading, spacing: 14) {
                loopLine("You fed an animal", "supplies went down")
                loopLine("You recorded a baseline", "so you can measure change")
                loopLine("You checked welfare", "a record a vet would ask for")
                loopLine("You confirmed a vaccination", "so the app reminds you")

                Text("That's the whole loop. Feed → measure → care → record. Every day, every animal.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.primaryText)
                    .padding(.top, 4)

                Text("Four badges earned")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 6)

                HStack(spacing: 8) {
                    ForEach(BadgeID.allCases) { badge in
                        VStack(spacing: 5) {
                            Image(systemName: badge.icon)
                                .font(.system(size: 18))
                                .foregroundStyle(Theme.green)
                            Text(badge.swahiliName)
                                .font(.system(size: 9, weight: .medium))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Theme.secondaryText)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Theme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    }
                }

                Button {
                    coordinator.continueToReadiness()
                } label: {
                    Text("I see it").frame(maxWidth: .infinity)
                }
                .accessibleButton()
                .padding(.top, 8)
            }
        }
    }

    private func loopLine(_ lead: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.green)
                .font(.system(size: 15))
            Text(lead).font(.system(size: 14, weight: .medium))
            Text("— \(detail)").font(.system(size: 14)).foregroundStyle(Theme.secondaryText)
        }
    }
}

// MARK: - Readiness

struct ReadinessView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared
    @ObservedObject private var rewards = RewardsStore.shared

    private var isCommercial: Bool { coordinator.isCommercialFallback }

    var body: some View {
        OnboardingPage(
            title: "You're ready.",
            subtitle: "You've practised feeding, recording a baseline, adding a welfare check and tracking a vaccination. You've seen how MifugoCare asks before it acts.",
            percent: 95
        ) {
            VStack(spacing: 10) {
                if !isCommercial {
                    Button {
                        coordinator.chooseStartFarm()
                    } label: {
                        Text("Start my own farm").frame(maxWidth: .infinity)
                    }
                    .accessibleButton()
                } else {
                    Link(destination: URL(string: "mailto:hello@klaxondigital.co.ke?subject=MifugoCare%20commercial%20farm")!) {
                        Text("Contact us about your commercial farm")
                            .frame(maxWidth: .infinity)
                    }
                    .accessibleButton()
                }

                Button {
                    coordinator.keepExploring()
                } label: {
                    Text("Keep exploring the demo")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .foregroundStyle(Theme.green)
            }

            if isCommercial {
                Text("The medium farm stays available while you explore.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)
            }

            Divider().padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text("Where would you like to go next?")
                    .font(.system(size: 16, weight: .semibold))
                Text("Recommended for you: Quick win.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)

                HStack(spacing: 8) {
                    ForEach(ChallengeChoice.allCases) { challenge in
                        Button {
                            coordinator.chooseChallenge(challenge)
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: challenge.icon)
                                    .font(.system(size: 17))
                                Text(challenge.title)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(challenge.subtitle)
                                    .font(.system(size: 9))
                                    .foregroundStyle(Theme.secondaryText)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                (coordinator.selections.challenge == challenge
                                 ? Theme.green.opacity(0.15)
                                 : Theme.cardBackground)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                                    .stroke(coordinator.selections.challenge == challenge
                                            ? Theme.green : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "star.fill").foregroundStyle(Theme.amber)
                Text("Sifa balance: \(rewards.balance)")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
            }
            .padding(.top, 4)
        }
    }
}

// MARK: - Prerequisites

struct PrerequisitesView: View {
    @ObservedObject var coordinator = OnboardingCoordinator.shared

    private let items: [(String, String)] = [
        ("scalemass", "A weighing scale (for weight and baseline)"),
        ("thermometer", "A thermometer (for temperature)"),
        ("bag.fill", "Your feed on hand (bag or ingredients)"),
        ("syringe", "Any vaccines due in the next 30 days")
    ]

    var body: some View {
        OnboardingPage(
            title: "Before you start your own farm",
            subtitle: "The practice ground needed nothing. Your real farm needs a few things — because the records only matter if they're real.",
            percent: 97,
            onBack: { coordinator.backToReadiness() }
        ) {
            ForEach(items, id: \.1) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.0)
                        .foregroundStyle(Theme.green)
                        .frame(width: 26)
                    Text(item.1)
                        .font(.system(size: 14))
                    Spacer()
                }
                .padding(14)
                .background(Theme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            }

            Text("Don't have everything? Start anyway — the app saves what you have and prompts for the rest.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondaryText)

            Button {
                coordinator.choosePrerequisitesReady()
            } label: {
                Text("I'm ready").frame(maxWidth: .infinity)
            }
            .accessibleButton()

            Button {
                coordinator.backToReadiness()
            } label: {
                Text("Not yet").frame(maxWidth: .infinity).padding(.vertical, 10)
            }
            .foregroundStyle(Theme.secondaryText)
        }
    }
}

// MARK: - Badge toast / components

struct BadgeEarnedCard: View {
    let badge: BadgeID
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: badge.icon)
                .font(.system(size: compact ? 18 : 22))
                .foregroundStyle(Theme.green)
                .frame(width: compact ? 26 : 34)
            VStack(alignment: .leading, spacing: 2) {
                Text("Badge earned · \(badge.swahiliName)")
                    .font(.system(size: compact ? 12 : 14, weight: .semibold))
                Text(badge.englishName)
                    .font(.system(size: compact ? 10 : 12))
                    .foregroundStyle(Theme.secondaryText)
                if !compact {
                    Text(badge.meaning)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondaryText)
                        .padding(.top, 2)
                }
            }
            Spacer()
        }
        .padding(compact ? 10 : 14)
        .background(Theme.green.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(Theme.green.opacity(0.25), lineWidth: 1)
        )
    }
}

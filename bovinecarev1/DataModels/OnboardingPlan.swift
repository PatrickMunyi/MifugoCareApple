// MifugoCare — OnboardingPlan.swift
// v3.4 practice-ground onboarding: species, activities, size bands, practices,
// badges and the persisted onboarding state.
// Klaxon Digital · December 2026

import Foundation

// MARK: - Species

enum FarmerSpecies: String, Codable, CaseIterable, Identifiable {
    case cattle, chicken, pig, goat, sheep

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cattle:  return "Cattle"
        case .chicken: return "Chicken"
        case .pig:     return "Pig"
        case .goat:    return "Goat"
        case .sheep:   return "Sheep"
        }
    }

    var swahiliName: String {
        switch self {
        case .cattle:  return "Ng'ombe"
        case .chicken: return "Kuku"
        case .pig:     return "Nguruwe"
        case .goat:    return "Mbuzi"
        case .sheep:   return "Kondoo"
        }
    }

    var emoji: String {
        switch self {
        case .cattle:  return "🐄"
        case .chicken: return "🐔"
        case .pig:     return "🐖"
        case .goat:    return "🐐"
        case .sheep:   return "🐑"
        }
    }

    var activities: [FarmerActivity] {
        switch self {
        case .cattle:  return [.dairy, .beef]
        case .chicken: return [.broiler, .layer]
        case .pig:     return [.growOut, .breeding]
        case .goat:    return [.dairy, .meat]
        case .sheep:   return [.meat, .wool]
        }
    }

    /// Mid-journey demo start: (current day, cycle length).
    var demoDay: (current: Int, total: Int) {
        switch self {
        case .cattle:  return (90, 305)
        case .chicken: return (21, 42)
        case .pig:     return (60, 150)
        case .goat:    return (45, 150)
        case .sheep:   return (45, 150)
        }
    }

    var breeds: [String] {
        switch self {
        case .cattle:  return ["Friesian", "Jersey", "Ayrshire", "Friesian Cross"]
        case .chicken: return ["Rainbow Rooster", "Kuroiler", "Improved Kienyeji"]
        case .pig:     return ["Large White", "Landrace", "Duroc cross"]
        case .goat:    return ["Galla", "Small East African", "Boer cross"]
        case .sheep:   return ["Dorper", "Red Maasai", "Merino cross"]
        }
    }

    var animalNames: [String] {
        switch self {
        case .cattle:  return ["Daisy", "Bella", "Rose", "Nala", "Kesi", "Mrembo"]
        case .chicken: return ["Kuku 01", "Kuku 02", "Kuku 03", "Kuku 04", "Kuku 05", "Kuku 06"]
        case .pig:     return ["Nguruwe 01", "Nguruwe 02", "Nguruwe 03", "Nguruwe 04", "Nguruwe 05", "Nguruwe 06"]
        case .goat:    return ["Mbuzi 01", "Mbuzi 02", "Mbuzi 03", "Mbuzi 04", "Mbuzi 05", "Mbuzi 06"]
        case .sheep:   return ["Kondoo 01", "Kondoo 02", "Kondoo 03", "Kondoo 04", "Kondoo 05", "Kondoo 06"]
        }
    }

    var adultWeightKg: Double {
        switch self {
        case .cattle:  return 420
        case .chicken: return 2.0
        case .pig:     return 85
        case .goat:    return 42
        case .sheep:   return 48
        }
    }

    var welfarePreventive: String {
        switch self {
        case .cattle:  return "Cattle dip"
        case .chicken: return "Beak trimming"
        case .pig:     return "Hoof trimming"
        case .goat:    return "Hoof trimming"
        case .sheep:   return "Hoof trimming"
        }
    }

    var welfareMonitoring: String {
        switch self {
        case .cattle:  return "Lameness check (1–5)"
        case .chicken: return "Feather cover and vent check"
        case .pig:     return "Tail-biting and enrichment"
        case .goat:    return "Body condition and FAMACHA"
        case .sheep:   return "Fleece and skin check"
        }
    }

    func welfarePreventive(for activity: FarmerActivity) -> String {
        if self == .chicken {
            return activity == .broiler ? "Footpad dermatitis check" : "Beak trimming"
        }
        switch self {
        case .cattle:  return "Cattle dip"
        case .pig:     return "Hoof trimming"
        case .goat, .sheep: return "Hoof trimming"
        default:       return welfarePreventive
        }
    }

    func welfareMonitoring(for activity: FarmerActivity) -> String {
        if self == .chicken {
            return activity == .broiler ? "Stocking density and ventilation" : "Feather cover and vent check"
        }
        return welfareMonitoring
    }

    var vaccinationName: String {
        switch self {
        case .cattle:  return "FMD vaccination"
        case .chicken: return "Newcastle vaccination"
        case .pig:     return "CSF vaccination"
        case .goat:    return "PPR vaccination"
        case .sheep:   return "PPR vaccination"
        }
    }

    func demoCycle(for activity: FarmerActivity) -> (current: Int, total: Int) {
        if self == .chicken {
            return activity == .layer ? (28, 365) : (21, 42)
        }
        return demoDay
    }

    var activityLabel: String {
        switch self {
        case .cattle:  return "dairy"
        case .chicken: return "poultry"
        case .pig:     return "pig"
        case .goat:    return "goat"
        case .sheep:   return "sheep"
        }
    }

    /// Broilers are still growing on day 21; layers are already laying.
    func stage(for activity: FarmerActivity) -> AnimalStage {
        switch self {
        case .cattle:  return .production
        case .chicken: return activity == .layer ? .production : .growth
        case .pig:     return activity == .breeding ? .breeding : .growth
        case .goat, .sheep: return .production
        }
    }
}

// MARK: - Activity

enum FarmerActivity: String, Codable, CaseIterable, Identifiable {
    case dairy, beef, broiler, layer, growOut, breeding, meat, wool

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dairy:    return "Dairy"
        case .beef:     return "Beef"
        case .broiler:  return "Broiler"
        case .layer:    return "Layers"
        case .growOut:  return "Grow-out"
        case .breeding: return "Breeding"
        case .meat:     return "Meat"
        case .wool:     return "Wool"
        }
    }

    var swahiliName: String {
        switch self {
        case .dairy:    return "Maziwa"
        case .beef:     return "Nyama"
        case .broiler:  return "Kuku wa nyama"
        case .layer:    return "Kuku wa mayai"
        case .growOut:  return "Ufugaji"
        case .breeding: return "Uzalishaji"
        case .meat:     return "Nyama"
        case .wool:     return "Pamba"
        }
    }

    var emoji: String {
        switch self {
        case .dairy:    return "🥛"
        case .beef:     return "🥩"
        case .broiler:  return "🍗"
        case .layer:    return "🥚"
        case .growOut:  return "🐖"
        case .breeding: return "🐽"
        case .meat:     return "🍖"
        case .wool:     return "🧶"
        }
    }

    var detail: String {
        switch self {
        case .dairy:    return "Milk production and lactation records"
        case .beef:     return "Growth, weight and offtake records"
        case .broiler:  return "Meat birds on a 42-day cycle"
        case .layer:    return "Egg layers on a laying cycle"
        case .growOut:  return "Pigs from weaner to market weight"
        case .breeding: return "Sows, boars and piglet records"
        case .meat:     return "Meat animals, weight and condition"
        case .wool:     return "Wool sheep, fleece and condition"
        }
    }

    var producesMilk: Bool { self == .dairy }
}

// MARK: - Size band

enum SizeBand: String, Codable, CaseIterable, Identifiable {
    case small, upcoming, commercial

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small:      return "Small-scale"
        case .upcoming:   return "Upcoming"
        case .commercial: return "Commercial"
        }
    }

    var subtitle: String {
        switch self {
        case .small:      return "You farm alone or with family"
        case .upcoming:   return "You're growing, not yet commercial"
        case .commercial: return "We'll load a medium demo farm"
        }
    }

    var detail: String {
        switch self {
        case .small:      return "1–3 cows · up to 200 chickens · 1–10 pigs"
        case .upcoming:   return "4–6 cows · 201–1,000 chickens · 11–50 pigs"
        case .commercial: return "7+ cows · 1,000+ chickens · 100+ pigs"
        }
    }

    /// Seed count (capped in the seeder so the demo stays fast).
    func seedCount(for species: FarmerSpecies) -> Int {
        switch species {
        case .cattle:
            return self == .small ? 3 : (self == .upcoming ? 6 : 12)
        case .chicken:
            return self == .small ? 120 : (self == .upcoming ? 400 : 800)
        case .pig:
            return self == .small ? 3 : (self == .upcoming ? 6 : 30)
        case .goat, .sheep:
            return self == .small ? 4 : (self == .upcoming ? 6 : 12)
        }
    }

    func band(for count: Int, species: FarmerSpecies) -> SizeBand {
        switch species {
        case .cattle:  return count <= 3 ? .small : (count <= 6 ? .upcoming : .commercial)
        case .chicken: return count <= 200 ? .small : (count <= 1000 ? .upcoming : .commercial)
        case .pig:     return count <= 10 ? .small : (count <= 50 ? .upcoming : .commercial)
        case .goat, .sheep: return count <= 10 ? .small : (count <= 50 ? .upcoming : .commercial)
        }
    }

    static func from(count: Int, species: FarmerSpecies) -> SizeBand {
        SizeBand.small.band(for: count, species: species)
    }
}

// MARK: - Anchor intent

enum AnchorIntent: String, Codable, CaseIterable, Identifiable {
    case costs, production, health, proof

    var id: String { rawValue }
    var title: String {
        switch self {
        case .costs:      return "Know what my farm spends"
        case .production: return "Improve milk, eggs or growth"
        case .health:     return "Keep health and vet records"
        case .proof:      return "Prove what my farm earns"
        }
    }
    var subtitle: String {
        switch self {
        case .costs:      return "Feed, medicine and restock costs in one place"
        case .production: return "See the trend, not just today's number"
        case .health:     return "Vaccinations, treatments and welfare checks"
        case .proof:      return "Records a buyer, lender or vet would trust"
        }
    }
    var icon: String {
        switch self {
        case .costs:      return "cart.fill"
        case .production: return "chart.line.uptrend.xyaxis"
        case .health:     return "cross.case.fill"
        case .proof:      return "doc.text.fill"
        }
    }
}

// MARK: - Practices and badges

enum PracticeID: String, Codable, CaseIterable, Identifiable {
    case feeding, baseline, welfare, vaccination

    var id: String { rawValue }

    var title: String {
        switch self {
        case .feeding:     return "Adjust feeding"
        case .baseline:    return "Record a baseline"
        case .welfare:     return "Add a welfare check"
        case .vaccination: return "Confirm vaccination"
        }
    }

    var subtitle: String {
        switch self {
        case .feeding:     return "Change today's feed, watch supplies go down"
        case .baseline:    return "Weight, body condition and an optional photo"
        case .welfare:     return "A record a vet or buyer would ask for"
        case .vaccination: return "Keep the health calendar live"
        }
    }

    var icon: String {
        switch self {
        case .feeding:     return "fork.knife"
        case .baseline:    return "scalemass.fill"
        case .welfare:     return "hand.raised.fill"
        case .vaccination: return "syringe.fill"
        }
    }

    var badge: BadgeID {
        switch self {
        case .feeding:     return .firstStep
        case .baseline:    return .accurateMeasure
        case .welfare:     return .carefulFarmer
        case .vaccination: return .caretaker
        }
    }

    var progressPercent: Int {
        switch self {
        case .feeding:     return 30
        case .baseline:    return 50
        case .welfare:     return 70
        case .vaccination: return 85
        }
    }
}

enum BadgeID: String, Codable, CaseIterable, Identifiable {
    case firstStep, accurateMeasure, carefulFarmer, caretaker

    var id: String { rawValue }

    var swahiliName: String {
        switch self {
        case .firstStep:       return "Hatua ya Kwanza"
        case .accurateMeasure: return "Kipimo Sahihi"
        case .carefulFarmer:   return "Mkulima Makini"
        case .caretaker:       return "Mlezi"
        }
    }

    var englishName: String {
        switch self {
        case .firstStep:       return "First Step"
        case .accurateMeasure: return "Accurate Measure"
        case .carefulFarmer:   return "Careful Farmer"
        case .caretaker:       return "Caretaker"
        }
    }

    var meaning: String {
        switch self {
        case .firstStep:       return "You made your first entry. The journal has begun."
        case .accurateMeasure: return "You recorded a baseline. Now change can be measured."
        case .carefulFarmer:   return "You added a welfare record. A vet or buyer would ask for this."
        case .caretaker:       return "You confirmed a vaccination. The health calendar is live."
        }
    }

    var icon: String {
        switch self {
        case .firstStep:       return "shoeprints.fill"
        case .accurateMeasure: return "scalemass.fill"
        case .carefulFarmer:   return "hand.raised.fill"
        case .caretaker:       return "shield.lefthalf.filled"
        }
    }
}

// MARK: - Challenge matcher

enum ChallengeChoice: String, Codable, CaseIterable, Identifiable {
    case quickWin, fullChallenge, squad

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quickWin:      return "Quick win"
        case .fullChallenge: return "Full challenge"
        case .squad:         return "With others"
        }
    }
    var subtitle: String {
        switch self {
        case .quickWin:      return "42-day Dash"
        case .fullChallenge: return "Your race"
        case .squad:         return "Squad"
        }
    }
    var icon: String {
        switch self {
        case .quickWin:      return "bolt.fill"
        case .fullChallenge: return "flag.checkered"
        case .squad:         return "person.3.fill"
        }
    }
}

// MARK: - Consent

enum ConsentChoice: String, Codable {
    case notAsked, granted, declined
}

// MARK: - Onboarding steps

enum OnboardingStep: String, Codable {
    case welcome
    case animal
    case activity
    case sizeBand
    case anchorIntent
    case demoIntro
    case demo
    case loop
    case readiness
    case prerequisites
    case transition
    case commercialFallback
    case completed

    /// Steps that display the demo practice ground / demo-derived screens.
    var usesDemoData: Bool {
        switch self {
        case .demo, .loop, .readiness, .prerequisites, .transition, .commercialFallback:
            return true
        default:
            return false
        }
    }

    /// Legacy raw values from the v2.8 onboarding.
    static func migrated(_ raw: String) -> OnboardingStep {
        if let step = OnboardingStep(rawValue: raw) { return step }
        switch raw {
        case "completed":      return .completed
        case "demoIntro":      return .demoIntro
        case "welcome":        return .welcome
        default:               return .welcome
        }
    }
}

// MARK: - Persisted selections

struct OnboardingSelections: Codable, Equatable {
    var species: FarmerSpecies?
    var activity: FarmerActivity?
    var band: SizeBand?
    var anchor: AnchorIntent?
    var completedPractices: [PracticeID] = []
    var photoConsent: ConsentChoice = .notAsked
    var locationConsent: ConsentChoice = .notAsked
    var challenge: ChallengeChoice?
    var photoGranted: Bool = false
    var commercialFallback: Bool = false

    var scenarioID: String {
        let species = species?.rawValue ?? "cattle"
        let activity = activity?.rawValue ?? "dairy"
        let band = band?.rawValue ?? "small"
        return "\(species)-\(activity)-\(band)"
    }

    var completedCount: Int { completedPractices.count }
    var progress: Double { Double(completedCount) / 4.0 }
    var isReadyForLoop: Bool { completedPractices.count >= 4 }
}

struct PersistedOnboardingState: Codable {
    var step: OnboardingStep
    var selections: OnboardingSelections
}

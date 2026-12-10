// MifugoCare — AccessibilityManager.swift
// Centralized accessibility settings for the entire app
// Klaxon Digital · April 2026

import SwiftUI
import Combine

// MARK: - Accessibility Manager (Singleton)

class AccessibilityManager: ObservableObject {
    static let shared = AccessibilityManager()
    
    // Published properties that will trigger UI updates across the app
    @Published var fontSizeMultiplier: Double
    @Published var highContrastMode: Bool
    @Published var reduceMotion: Bool
    @Published var voiceOverHaptics: Bool
    @Published var increaseButtonSizes: Bool
    @Published var useLargerTouchTargets: Bool
    
    // Additional accessibility features
    @Published var highContrastTextOnly: Bool
    @Published var boldText: Bool
    @Published var buttonShapes: Bool
    
    private init() {
        // Initialize all stored properties first
        self.fontSizeMultiplier = 1.0
        self.highContrastMode = false
        self.reduceMotion = false
        self.voiceOverHaptics = true
        self.increaseButtonSizes = false
        self.useLargerTouchTargets = true
        self.highContrastTextOnly = false
        self.boldText = false
        self.buttonShapes = false
        
        // Then load saved values from UserDefaults
        let savedFontSize = UserDefaults.standard.double(forKey: "fontSizeMultiplier")
        if savedFontSize > 0 {
            self.fontSizeMultiplier = savedFontSize
        }
        
        self.highContrastMode = UserDefaults.standard.bool(forKey: "highContrastMode")
        self.reduceMotion = UserDefaults.standard.bool(forKey: "reduceMotion")
        self.voiceOverHaptics = UserDefaults.standard.bool(forKey: "voiceOverHaptics")
        self.increaseButtonSizes = UserDefaults.standard.bool(forKey: "increaseButtonSizes")
        self.useLargerTouchTargets = UserDefaults.standard.bool(forKey: "useLargerTouchTargets")
        self.highContrastTextOnly = UserDefaults.standard.bool(forKey: "highContrastTextOnly")
        self.boldText = UserDefaults.standard.bool(forKey: "boldText")
        self.buttonShapes = UserDefaults.standard.bool(forKey: "buttonShapes")
        
        // Set default values for new settings if not present
        if !UserDefaults.standard.contains(key: "voiceOverHaptics") {
            self.voiceOverHaptics = true
            UserDefaults.standard.set(true, forKey: "voiceOverHaptics")
        }
        if !UserDefaults.standard.contains(key: "increaseButtonSizes") {
            self.increaseButtonSizes = false
            UserDefaults.standard.set(false, forKey: "increaseButtonSizes")
        }
        if !UserDefaults.standard.contains(key: "useLargerTouchTargets") {
            self.useLargerTouchTargets = true
            UserDefaults.standard.set(true, forKey: "useLargerTouchTargets")
        }
        if !UserDefaults.standard.contains(key: "highContrastTextOnly") {
            self.highContrastTextOnly = false
            UserDefaults.standard.set(false, forKey: "highContrastTextOnly")
        }
        if !UserDefaults.standard.contains(key: "boldText") {
            self.boldText = false
            UserDefaults.standard.set(false, forKey: "boldText")
        }
        if !UserDefaults.standard.contains(key: "buttonShapes") {
            self.buttonShapes = false
            UserDefaults.standard.set(false, forKey: "buttonShapes")
        }
        
        // Note: UIAccessibility.isBoldTextEnabled and buttonShapesEnabled are read-only
        // They reflect system settings, cannot be set programmatically
    }
    
    func resetToDefaults() {
        fontSizeMultiplier = 1.0
        highContrastMode = false
        reduceMotion = false
        voiceOverHaptics = true
        increaseButtonSizes = false
        useLargerTouchTargets = true
        highContrastTextOnly = false
        boldText = false
        buttonShapes = false
        
        // Post notification for views to refresh
        NotificationCenter.default.post(name: .accessibilitySettingsChanged, object: nil)
    }
    
    // Helper method to check if any accessibility features are active
    var hasActiveAccessibilityFeatures: Bool {
        return fontSizeMultiplier != 1.0 ||
               highContrastMode ||
               reduceMotion ||
               increaseButtonSizes ||
               useLargerTouchTargets ||
               boldText ||
               buttonShapes
    }
}

extension UserDefaults {
    func contains(key: String) -> Bool {
        return object(forKey: key) != nil
    }
}

extension Notification.Name {
    static let accessibilitySettingsChanged = Notification.Name("accessibilitySettingsChanged")
}

// MARK: - Dynamic Font Helpers

extension Font {
    func dynamicSize(_ multiplier: Double) -> Font {
        let currentSize = UIFont.preferredFont(forTextStyle: .body).pointSize
        return .system(size: currentSize * multiplier, weight: .regular)
    }
}

// MARK: - View Modifiers for Accessibility

struct DynamicFontModifier: ViewModifier {
    @ObservedObject var accessibility = AccessibilityManager.shared
    let baseSize: CGFloat
    let weight: Font.Weight
    let design: Font.Design
    
    init(baseSize: CGFloat, weight: Font.Weight, design: Font.Design = .default) {
        self.baseSize = baseSize
        self.weight = weight
        self.design = design
    }
    
    func body(content: Content) -> some View {
        let finalWeight = accessibility.boldText ? .bold : weight
        content
            .font(.system(size: baseSize * accessibility.fontSizeMultiplier, weight: finalWeight, design: design))
    }
}

struct ReduceMotionModifier: ViewModifier {
    @ObservedObject var accessibility = AccessibilityManager.shared
    
    func body(content: Content) -> some View {
        if accessibility.reduceMotion {
            content
                .animation(nil, value: UUID())
                .transaction { $0.animation = nil }
        } else {
            content
        }
    }
}

struct HighContrastForegroundModifier: ViewModifier {
    @ObservedObject var accessibility = AccessibilityManager.shared
    
    func body(content: Content) -> some View {
        if accessibility.highContrastMode && !accessibility.highContrastTextOnly {
            content.foregroundStyle(.white)
        } else {
            content
        }
    }
}

extension View {
    func dynamicFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(DynamicFontModifier(baseSize: size, weight: weight, design: design))
    }
    
    func adaptiveForeground(_ normalColor: Color) -> some View {
        modifier(HighContrastForegroundModifier())
            .foregroundStyle(normalColor)
    }
    
    func withReducedMotion() -> some View {
        modifier(ReduceMotionModifier())
    }
    
    func accessibleButton() -> some View {
        self.buttonStyle(AccessibleButtonStyle())
    }
}

// MARK: - Accessible Button Style

struct AccessibleButtonStyle: ButtonStyle {
    @ObservedObject var accessibility = AccessibilityManager.shared
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, accessibility.increaseButtonSizes ? 16 : 12)
            .padding(.horizontal, accessibility.increaseButtonSizes ? 24 : 16)
            .background(
                configuration.isPressed
                    ? Theme.green.opacity(0.8)
                    : Theme.green
            )
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .scaleEffect(configuration.isPressed && !accessibility.reduceMotion ? 0.98 : 1.0)
            .animation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - Accessibility Preview Helper

struct AccessibilityPreviewModifier: ViewModifier {
    @ObservedObject var accessibility = AccessibilityManager.shared
    
    func body(content: Content) -> some View {
        if accessibility.reduceMotion {
            content
                .animation(nil, value: UUID())
                .transaction { $0.animation = nil }
        } else {
            content
        }
    }
}

extension View {
    func withAccessibilityAnimation() -> some View {
        modifier(AccessibilityPreviewModifier())
    }
}

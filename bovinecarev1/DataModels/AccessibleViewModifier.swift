// MifugoCare — AccessibleViewModifier.swift
// Apply to any view to automatically handle accessibility
// Klaxon Digital · April 2026

import SwiftUI

struct AppAccessibleViewModifier: ViewModifier {
    @ObservedObject var accessibility = AccessibilityManager.shared
    
    func body(content: Content) -> some View {
        content
            .animation(accessibility.reduceMotion ? nil : .default, value: UUID())
            .preferredColorScheme(accessibility.highContrastMode ? .dark : nil)
    }
}

extension View {
    func appAccessible() -> some View {
        modifier(AppAccessibleViewModifier())
    }
}

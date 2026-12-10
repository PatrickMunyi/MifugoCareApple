// MifugoCare — GlobalAccessibilitySettingsView.swift
// Accessible from anywhere in the app
// Klaxon Digital · April 2026

import SwiftUI

struct GlobalAccessibilitySettingsView: View {
    @ObservedObject var accessibility = AccessibilityManager.shared
    @Environment(\.dismiss) private var dismiss
    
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
                        
                        Picker("Font Size", selection: $accessibility.fontSizeMultiplier) {
                            ForEach(fontSizeOptions, id: \.1) { option in
                                Text(option.0).tag(option.1)
                            }
                        }
                        .pickerStyle(.segmented)
                        
                        // Live preview - using dynamicFont modifier
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Preview")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("The quick brown fox jumps over the lazy dog.")
                                    .dynamicFont(size: 17, weight: .regular)
                                Text("Farm statistics and animal records")
                                    .dynamicFont(size: 14, weight: .regular)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Display Settings")
                        .dynamicFont(size: 13, weight: .semibold)
                }
                
                Section {
                    Toggle(isOn: $accessibility.highContrastMode) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("High Contrast Mode", systemImage: "circle.righthalf.filled")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Increases contrast for better readability")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                    
                    Toggle(isOn: $accessibility.highContrastTextOnly) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("High Contrast Text Only", systemImage: "textformat")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Only increase text contrast, keep backgrounds normal")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                    
                    Toggle(isOn: $accessibility.boldText) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Bold Text", systemImage: "bold")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Makes all text bold for better readability")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                } header: {
                    Text("Visual Accessibility")
                        .dynamicFont(size: 13, weight: .semibold)
                }
                
                Section {
                    Toggle(isOn: $accessibility.reduceMotion) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Reduce Motion", systemImage: "figure.walk.motion")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Minimizes animations and transitions")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                    
                    Toggle(isOn: $accessibility.voiceOverHaptics) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("VoiceOver Haptics", systemImage: "waveform")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Vibrations for VoiceOver interactions")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                    
                    Toggle(isOn: $accessibility.buttonShapes) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Button Shapes", systemImage: "rectangle.on.rectangle")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Adds shapes to buttons for easier identification")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                } header: {
                    Text("Interaction")
                        .dynamicFont(size: 13, weight: .semibold)
                }
                
                Section {
                    Toggle(isOn: $accessibility.increaseButtonSizes) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Increase Button Sizes", systemImage: "button.programmable")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Makes all buttons larger and easier to tap")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                    
                    Toggle(isOn: $accessibility.useLargerTouchTargets) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Larger Touch Targets", systemImage: "hand.tap")
                                .dynamicFont(size: 17, weight: .regular)
                            Text("Increases spacing between interactive elements")
                                .dynamicFont(size: 12, weight: .regular)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.green)
                } header: {
                    Text("Touch & Interaction")
                        .dynamicFont(size: 13, weight: .semibold)
                }
                
                Section {
                    Button("Reset to Defaults") {
                        withAnimation {
                            accessibility.resetToDefaults()
                            if accessibility.voiceOverHaptics {
                                UINotificationFeedbackGenerator().notificationOccurred(.success)
                            }
                        }
                    }
                    .dynamicFont(size: 17, weight: .regular)
                    .foregroundStyle(Theme.blue)
                }
                
                Section {
                    VStack(spacing: 8) {
                        Text("These settings apply to the entire app and are saved automatically.")
                            .dynamicFont(size: 12, weight: .regular)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Text("VoiceOver users: Double-tap with three fingers to toggle accessibility settings")
                            .dynamicFont(size: 11, weight: .regular)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("Accessibility")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                        if accessibility.voiceOverHaptics {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
                    .dynamicFont(size: 17, weight: .semibold)
                    .foregroundStyle(Theme.green)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    GlobalAccessibilitySettingsView()
}

// MifugoCare — MainActionButton.swift
// Sticky primary action bar used by task completion, practice sheets and
// restocking. The button never scrolls out of view and is always green when
// the form is valid, gray when it is not.
// Klaxon Digital · December 2026

import SwiftUI

struct MainActionButton: View {
    let title: String
    var systemImage: String? = "checkmark.circle.fill"
    var isEnabled: Bool = true
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 17, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .foregroundStyle(isEnabled ? Color.white : Color.white.opacity(0.75))
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .background(isEnabled ? Theme.green : Color.gray.opacity(0.35))
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || isLoading)
        .accessibilityLabel(title)
        .accessibilityHint(isEnabled ? "Completes this action" : "Fill in the required details first")
    }
}

struct MainActionBar<Content: View>: View {
    @ViewBuilder let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            content
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, Theme.Spacing.sm)
        }
        .background(.regularMaterial)
    }
}

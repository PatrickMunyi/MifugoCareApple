//
//  ReportsView.swift
//  MifugoCare
//
//  Farm reports dashboard with summary cards
//  Klaxon Digital · April 2026
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
                    
                    // Monthly Overview Card
                    ReportCard(title: "Monthly Overview") {
                        NavigationLink(destination: MonthlyOverviewView()) {
                            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                                Text("View detailed monthly report")
                                    .font(Theme.Font.subheadline)
                                    .foregroundStyle(Theme.secondaryText)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    // Additional report cards can be added here
                    // ReportCard(title: "Health Summary") { ... }
                    // ReportCard(title: "Milk Production") { ... }
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.xl)
            }
            .background(Theme.groupedBackground)
            .navigationTitle("Reports")
        }
    }
}

// MARK: - Report Card Container

struct ReportCard<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text(title)
                .font(Theme.Font.headline)
                .foregroundStyle(Theme.primaryText)
            content
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
    }
}

#Preview {
    ReportsView().environmentObject(AppViewModel())
}

//
//  AnalyticsView.swift
//  SubTrack
//
//  Ultra-minimalist analytics dashboard.
//

import SwiftUI
import Charts

/// Ultra-minimalist analytics dashboard showing essential spending insights.
struct AnalyticsView: View {
    
    // MARK: - Environment
    
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: SubscriptionViewModel
    
    // MARK: - Computed Properties
    
    /// Category breakdown sorted by amount
    private var categoryBreakdown: [(category: SubscriptionCategory, amount: Double)] {
        var breakdown: [SubscriptionCategory: Double] = [:]
        
        for subscription in viewModel.subscriptions {
            let category = subscription.subscriptionCategory
            breakdown[category, default: 0] += subscription.convertedMonthlyCost
        }
        
        return breakdown.map { ($0.key, $0.value) }
            .sorted { $0.amount > $1.amount }
    }
    
    /// Top subscriptions
    private var topSubscriptions: [Subscription] {
        Array(viewModel.subscriptions.sorted { $0.convertedMonthlyCost > $1.convertedMonthlyCost }.prefix(3))
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: AdaptiveSize.spacing(12)) {
                    if viewModel.hasSubscriptions {
                        // Total spending
                        totalSpendingSection

                        // Category breakdown with pie chart
                        categoryWithPieChart

                        // Top subscriptions
                        topSubscriptionsSection
                    } else {
                        emptyState
                    }
                }
                .adaptivePadding(.all, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("analytics.title".localized())
            .navigationBarTitleDisplayMode(.inline)

        }
    }

    // MARK: - Sections

    /// Total spending section
    private var totalSpendingSection: some View {
        VStack(spacing: 24) {
            // Main total
            VStack(spacing: 4) {
                Text("analytics.monthlyTotal".localized())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(CurrencyPreference.shared.format(viewModel.totalMonthlyExpenses))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mintGreen)
            }

            // Quick stats
            HStack(spacing: 0) {
                QuickStat(
                    label: "analytics.yearly".localized(),
                    value: CurrencyPreference.shared.format(viewModel.totalMonthlyExpenses * 12)
                )

                Divider()
                    .frame(height: 40)

                QuickStat(
                    label: "\(viewModel.subscriptions.count) \("analytics.subs".localized())",
                    value: CurrencyPreference.shared.format(
                        viewModel.subscriptions.isEmpty ? 0 : viewModel.totalMonthlyExpenses / Double(viewModel.subscriptions.count)
                    )
                )
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    /// Combined category breakdown with pie chart
    private var categoryWithPieChart: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("analytics.byCategory".localized())
                .font(.headline)

            HStack(alignment: .top, spacing: 20) {
                // Pie chart on the left
                if #available(iOS 17.0, *) {
                    Chart(categoryBreakdown, id: \.category) { item in
                        SectorMark(
                            angle: .value("Amount", item.amount),
                            innerRadius: .ratio(0.65),
                            angularInset: 1.5
                        )
                        .foregroundStyle(item.category.color.opacity(0.8))
                        .cornerRadius(3)
                    }
                    .frame(width: min(140, AdaptiveSize.width(140)), height: min(140, AdaptiveSize.width(140)))
                    .chartLegend(.hidden)
                } else {
                    // Fallback for iOS 16
                    Chart(categoryBreakdown, id: \.category) { item in
                        SectorMark(
                            angle: .value("Amount", item.amount),
                            innerRadius: .ratio(0.65)
                        )
                        .foregroundStyle(item.category.color.opacity(0.8))
                    }
                    .frame(width: 140, height: 140)
                }

                // Category list on the right
                VStack(spacing: 0) {
                    ForEach(Array(categoryBreakdown.enumerated()), id: \.element.category) { index, item in
                        if index > 0 {
                            Divider()
                        }

                        CompactCategoryRow(
                            category: item.category,
                            amount: item.amount,
                            percentage: (item.amount / viewModel.totalMonthlyExpenses) * 100
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    /// Top subscriptions section
    private var topSubscriptionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("analytics.biggestExpenses".localized())
                .font(.headline)
            
            VStack(spacing: 0) {
                ForEach(Array(topSubscriptions.enumerated()), id: \.element.id) { index, subscription in
                    if index > 0 {
                        Divider()
                            .padding(.leading, 20)
                    }

                    SimpleSubscriptionRow(
                        subscription: subscription
                    )
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    /// Empty state
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.doc.horizontal")
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)

            Text("analytics.noData".localized())
                .font(.title3)
                .fontWeight(.medium)

            Text("analytics.addSubscriptions".localized())
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 120)
    }
}

// MARK: - Components

/// Quick stat component
private struct QuickStat: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.callout)
                .fontWeight(.semibold)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Compact category row for horizontal layout
private struct CompactCategoryRow: View {
    let category: SubscriptionCategory
    let amount: Double
    let percentage: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.caption)
                    .foregroundStyle(category.color)
                    .frame(width: 20)

                Text(category.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
            }

            HStack(spacing: AdaptiveSize.spacing(24)) {
                Text(CurrencyPreference.shared.format(amount))
                    .font(.caption2)
                    .fontWeight(.semibold)

                Text("(\(Int(percentage))%)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }
}

/// Simple subscription row
private struct SimpleSubscriptionRow: View {
    let subscription: Subscription
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(subscription.subscriptionCategory.color.opacity(0.2))
                .frame(width: 8, height: 8)
            
            Text(subscription.name ?? "Unknown")
                .font(.subheadline)
                .lineLimit(1)
            
            Spacer()
            
            Text(CurrencyPreference.shared.format(subscription.convertedMonthlyCost))
                .font(.subheadline)
                .fontWeight(.semibold)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Preview

#Preview {
    AnalyticsView(
        viewModel: SubscriptionViewModel(
            context: PersistenceController.preview.container.viewContext
        )
    )
}

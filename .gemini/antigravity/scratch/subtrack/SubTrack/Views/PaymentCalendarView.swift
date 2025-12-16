//
//  PaymentCalendarView.swift
//  SubTrack
//
//  Payment calendar showing upcoming subscription renewals in a timeline format.
//

import SwiftUI

/// Payment calendar view displaying upcoming subscription renewals grouped by time periods.
struct PaymentCalendarView: View {
    
    // MARK: - Environment
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    // MARK: - Properties
    
    @ObservedObject var viewModel: SubscriptionViewModel
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.upcomingPayments.isEmpty {
                    emptyStateView
                } else {
                    paymentListView
                }
            }
            .navigationTitle("calendar.title".localized())
            .navigationBarTitleDisplayMode(.large)

        }
    }
    
    // MARK: - Subviews
    
    /// Main payment list grouped by sections
    private var paymentListView: some View {
        List {
            ForEach(viewModel.groupedPayments, id: \.section) { group in
                Section {
                    ForEach(group.payments, id: \.id) { subscription in
                        PaymentCardView(
                            subscription: subscription,
                            viewModel: viewModel
                        )
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowBackground(Color.clear)
                    }
                } header: {
                    sectionHeader(for: group.section)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }
    
    /// Section header with accent color based on urgency
    private func sectionHeader(for section: String) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(urgencyColor(for: section))
                .frame(width: 8, height: 8)
            
            Text(section)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(urgencyColor(for: section))
        }
        .padding(.vertical, 4)
    }
    
    /// Returns accent color based on section urgency - adaptive for dark/light mode
    private func urgencyColor(for section: String) -> Color {
        switch section {
        case "calendar.today".localized():
            return colorScheme == .dark ? Color.red.opacity(0.9) : Color.red
        case "calendar.tomorrow".localized():
            return colorScheme == .dark ? Color.orange.opacity(0.95) : Color.orange
        case "calendar.thisWeek".localized():
            return colorScheme == .dark ? Color.yellow.opacity(0.95) : Color(red: 0.9, green: 0.7, blue: 0.0)
        case "calendar.thisMonth".localized():
            return Color.mintGreen
        default:
            return .secondary
        }
    }
    
    /// Empty state when no upcoming payments
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.system(size: 60))
                .foregroundStyle(Color.mintGreen)
            
            Text("calendar.noUpcoming".localized())
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("calendar.noUpcomingDesc".localized())
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(UIColor.systemGroupedBackground))
    }
}

// MARK: - Payment Card View

/// Individual payment card showing subscription details
struct PaymentCardView: View {
    
    @Environment(\.colorScheme) private var colorScheme
    
    let subscription: Subscription
    let viewModel: SubscriptionViewModel
    
    private var categoryEnum: SubscriptionCategory {
        SubscriptionCategory(rawValue: subscription.category ?? "Other") ?? .other
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            iconView
            
            // Details
            VStack(alignment: .leading, spacing: 6) {
                Text(subscription.name ?? "Unknown")
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                // Category badge
                HStack(spacing: 4) {
                    Image(systemName: categoryEnum.icon)
                        .font(.system(size: 10))
                    Text(categoryEnum.displayName)
                        .font(.caption2)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(categoryEnum.color.opacity(0.2))
                .foregroundStyle(categoryEnum.color)
                .clipShape(Capsule())
                
                // Date info
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption2)
                    Text(subscription.formattedNextRenewalDate)
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Price
            VStack(alignment: .trailing, spacing: 4) {
                Text(subscription.formattedPrice)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
                
                Text(subscription.cycle.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background {
            // Glassmorphism background - adaptive for dark/light mode
            ZStack {
                if colorScheme == .dark {
                    // Dark mode: vibrant colors with blur
                    LinearGradient(
                        colors: [
                            Color.mintGreen.opacity(0.1),
                            Color.sageGreen.opacity(0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .background(.regularMaterial)
                    
                    // Subtle highlight
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.08),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    // Light mode: softer colors with material
                    LinearGradient(
                        colors: [
                            Color.mintGreen.opacity(0.2),
                            Color.sageGreen.opacity(0.25)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .background(.regularMaterial)
                    
                    // Light highlight
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.5),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    colorScheme == .dark 
                        ? Color.mintGreen.opacity(0.2)
                        : Color.mintGreen.opacity(0.3),
                    lineWidth: 1
                )
        }
        .shadow(
            color: colorScheme == .dark 
                ? Color.black.opacity(0.3)
                : Color.black.opacity(0.08),
            radius: 8,
            x: 0,
            y: 4
        )
    }
    
    /// Icon view with gradient background
    private var iconView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.iconGradient(for: subscription.iconName ?? "star.fill"))
                .frame(width: AdaptiveSize.iconSize(48), height: AdaptiveSize.iconSize(48))
            
            Image(systemName: subscription.iconName ?? "star.fill")
                .font(.system(size: 22))
                .foregroundStyle(.white)
        }
    }
}

// MARK: - Preview

#Preview {
    PaymentCalendarView(viewModel: {
        let viewModel = SubscriptionViewModel(context: PersistenceController.preview.container.viewContext)
        return viewModel
    }())
}

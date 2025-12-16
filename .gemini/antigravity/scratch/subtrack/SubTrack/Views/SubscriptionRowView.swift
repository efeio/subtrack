//
//  SubscriptionRowView.swift
//  SubTrack
//
//  Reusable row component for displaying a subscription in a list.
//

import SwiftUI

/// A row view displaying subscription icon, name, renewal date, and price.
/// Designed for use in a List or ForEach context.
struct SubscriptionRowView: View {
    
    // MARK: - Properties
    
    /// The subscription to display.
    @ObservedObject var subscription: Subscription
    
    // MARK: - Computed
    
    private var categoryEnum: SubscriptionCategory {
        SubscriptionCategory(rawValue: subscription.category ?? "Other") ?? .other
    }
    
    // MARK: - Body
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            iconView
            
            // Name and Category (Left aligned)
            VStack(alignment: .leading, spacing: 4) {
                Text(subscription.name ?? "Unknown")
                    .font(.body) // Slightly larger than subheadline
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                
                HStack(spacing: 6) {
                    // Category Badge
                    HStack(spacing: 4) {
                        Image(systemName: categoryEnum.icon)
                            .font(.system(size: 8))
                        Text(categoryEnum.displayName)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(categoryEnum.color.opacity(0.15))
                    .foregroundStyle(categoryEnum.color)
                    .clipShape(Capsule())
                    
                    // Renewal Date
                    Text(subscription.renewalDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            // Price and Cycle (Right aligned)
            VStack(alignment: .trailing, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(subscription.formattedPrice)
                        .font(.body)
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                }
                
                // Secondary currency display
                if let currencyCode = subscription.currencyCode, currencyCode != "TRY" {
                    let tlEquivalent = CurrencyConverter.shared.convertToPreferred(
                        amount: subscription.price,
                        from: currencyCode
                    )
                    Text("≈ ₺\(Int(tlEquivalent))")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                
                Text(subscription.cycle.displayName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 8)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .contentShape(RoundedRectangle(cornerRadius: 12)) // Makes entire row tappable with rounded shape
    }
    
    // MARK: - Subviews
    
    /// Icon view with gradient background based on subscription type.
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
    List {
        SubscriptionRowView(
            subscription: {
                let context = PersistenceController.preview.container.viewContext
                return Subscription.create(
                    in: context,
                    name: "Netflix",
                    price: 15.99,
                    cycle: .monthly,
                    startDate: Date(),
                    iconName: "tv.fill"
                )
            }()
        )
        
        SubscriptionRowView(
            subscription: {
                let context = PersistenceController.preview.container.viewContext
                return Subscription.create(
                    in: context,
                    name: "Spotify",
                    price: 9.99,
                    cycle: .monthly,
                    startDate: Calendar.current.date(byAdding: .day, value: -20, to: Date())!,
                    iconName: "music.note"
                )
            }()
        )
    }
}

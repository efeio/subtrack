//
//  EmptyStateView.swift
//  SubTrack
//
//  Friendly empty state displayed when no subscriptions exist.
//

import SwiftUI

/// A welcoming empty state view with illustration and call-to-action.
/// Displayed when the user has no subscriptions tracked yet.
struct EmptyStateView: View {
    
    // MARK: - Properties
    
    /// Action to execute when the add button is tapped.
    var onAddTapped: () -> Void = {}
    
    // MARK: - Body
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Illustration using SF Symbols
            ZStack {
                Circle()
                    .fill(Color.subtleGradient)
                    .frame(width: 140, height: 140)
                
                Image(systemName: "creditcard.and.123")
                    .font(.system(size: 56))
                    .foregroundStyle(Color.primaryGradient)
            }
            
            // Title and description
            VStack(spacing: 12) {
                Text("dashboard.noSubscriptions".localized())
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("dashboard.addFirst".localized())
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            // Add button
            Button(action: onAddTapped) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("subscription.add".localized())
                }
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color.primaryGradient)
                .clipShape(Capsule())
            }
            .padding(.top, 8)
            
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Preview

#Preview {
    EmptyStateView {
        print("Add tapped")
    }
}

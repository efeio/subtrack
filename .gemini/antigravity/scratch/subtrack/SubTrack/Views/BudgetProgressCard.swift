//
//  BudgetProgressCard.swift
//  SubTrack
//
//  Budget progress visualization card for dashboard.
//

import SwiftUI

/// Card displaying budget progress with glassmorphism effect
struct BudgetProgressCard: View {
    
    @ObservedObject var budgetManager: BudgetManager
    var onModeToggle: () -> Void = {}
    @Environment(\.colorScheme) private var colorScheme
    @State private var offset: CGFloat = 0
    @State private var isDismissing = false
    
    var body: some View {
        VStack(spacing: 12) {
            // Header with status
            HStack {
                Text("dashboard.budgetThisMonth".localized())
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                
                Spacer()
                
                // Mode Toggle
                Button {
                    onModeToggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: budgetManager.budgetModeSymbol)
                        // Optional: Show text if needed, but icon is cleaner
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(6)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(Circle())
                }
                .padding(.trailing, 4)
                
                Text(budgetManager.budgetStatus.displayText)
                    .font(.caption2) // Smaller font
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.8)) // More transparent background
                    .clipShape(Capsule())
            }
            
            // Horizontal Progress Bar
            VStack(spacing: 8) {
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.secondary.opacity(0.2))
                            .frame(height: 8)
                        
                        // Progress
                        RoundedRectangle(cornerRadius: 6)
                            .fill(statusColor)
                            .frame(
                                width: geometry.size.width * min(budgetManager.budgetProgress, 1.0),
                                height: 8
                            )
                            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: budgetManager.budgetProgress)
                    }
                }
                .frame(height: 8)
                
                // Amount details
                HStack {
                    // Left: Spent / Budget
                    HStack(spacing: 4) {
                        Text(formatCurrency(budgetManager.spentThisMonth))
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                        
                        Text("/ \(formatCurrency(budgetManager.budgetLimit))")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    
                    Spacer()
                    
                    // Right: Percentage
                    Text("\(budgetManager.progressPercentage)%")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(statusColor)
                }
                
                // Remaining/Over budget indicator
                if budgetManager.remainingBudget > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.green)
                        
                        Text("\(formatCurrency(budgetManager.remainingBudget)) \("dashboard.remaining".localized())")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                        
                        Spacer()
                    }
                } else if budgetManager.remainingBudget < 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.red)
                        
                        Text("\("dashboard.overBy".localized()) \(formatCurrency(abs(budgetManager.remainingBudget)))")
                            .font(.caption)
                            .foregroundStyle(.red)
                        
                        Spacer()
                    }
                }
            }

        }
        .padding(20) // Increased inner padding from 16 to 20
        .background {
            // Solid dark background for better contrast
            ZStack {
                // Base dark background
                // Base dark background - Reduced opacity
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.8), // Reduced from 0.9
                        Color.gray.opacity(0.7)   // Reduced from 0.8
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Subtle colored glow
                LinearGradient(
                    colors: [
                        statusColor.opacity(0.15),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    statusColor.opacity(0.6),  // More visible border
                    lineWidth: 1.5  // Thicker border
                )
        }
        .shadow(
            color: statusColor.opacity(0.3),  // Stronger shadow
            radius: 12,
            x: 0,
            y: 4
        )
        .offset(x: offset)
        .opacity(isDismissing ? 0 : 1)
        .gesture(
            DragGesture()
                .onChanged { gesture in
                    // Only allow left swipe
                    if gesture.translation.width < 0 {
                        offset = gesture.translation.width
                    }
                }
                .onEnded { gesture in
                    if gesture.translation.width < -100 {
                        // Dismiss threshold reached
                        dismissBudget()
                    } else {
                        // Snap back
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            offset = 0
                        }
                    }
                }
        )
    }
    
    // MARK: - Actions
    
    /// Dismiss the budget card
    private func dismissBudget() {
        withAnimation(.easeOut(duration: 0.3)) {
            offset = -400
            isDismissing = true
        }
        
        // Deactivate budget after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            budgetManager.deleteBudget()
        }
    }
    
    // MARK: - Computed Properties
    
    private var statusColor: Color {
        switch budgetManager.budgetStatus {
        case .safe:
            return Color.mintGreen
        case .warning:
            return Color.orange
        case .exceeded:
            return Color.red
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = CurrencyPreference.shared.selectedCurrency.rawValue
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "₺\(Int(amount))"
    }
}

// MARK: - Preview

#Preview("Safe Status", traits: .sizeThatFitsLayout) {
    BudgetProgressCard(budgetManager: {
        let manager = BudgetManager(context: PersistenceController.preview.container.viewContext)
        manager.budgetProgress = 0.65
        manager.spentThisMonth = 3250
        manager.budgetStatus = .safe
        manager.remainingBudget = 1750
        manager.currentBudget = {
            let budget = Budget(context: PersistenceController.preview.container.viewContext)
            budget.monthlyLimit = 5000
            budget.warningThreshold = 0.8
            budget.isActive = true
            return budget
        }()
        return manager
    }())
    .padding()
}

#Preview("Warning Status", traits: .sizeThatFitsLayout) {
    BudgetProgressCard(budgetManager: {
        let manager = BudgetManager(context: PersistenceController.preview.container.viewContext)
        manager.budgetProgress = 0.85
        manager.spentThisMonth = 4250
        manager.budgetStatus = .warning
        manager.remainingBudget = 750
        manager.currentBudget = {
            let budget = Budget(context: PersistenceController.preview.container.viewContext)
            budget.monthlyLimit = 5000
            budget.warningThreshold = 0.8
            budget.isActive = true
            return budget
        }()
        return manager
    }())
    .padding()
}

#Preview("Exceeded Status", traits: .sizeThatFitsLayout) {
    BudgetProgressCard(budgetManager: {
        let manager = BudgetManager(context: PersistenceController.preview.container.viewContext)
        manager.budgetProgress = 1.15
        manager.spentThisMonth = 5750
        manager.budgetStatus = .exceeded
        manager.remainingBudget = -750
        manager.currentBudget = {
            let budget = Budget(context: PersistenceController.preview.container.viewContext)
            budget.monthlyLimit = 5000
            budget.warningThreshold = 0.8
            budget.isActive = true
            return budget
        }()
        return manager
    }())
    .padding()
}

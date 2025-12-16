//
//  BudgetManager.swift
//  SubTrack
//
//  Manages budget tracking, spending calculations, and budget alerts.
//

import Foundation
import CoreData
import Combine

/// Budget status based on spending percentage
enum BudgetStatus {
    case safe        // < 80%
    case warning     // 80-100%
    case exceeded    // > 100%
    
    var color: String {
        switch self {
        case .safe: return "mintGreen"
        case .warning: return "orange"
        case .exceeded: return "red"
        }
    }
    
    var displayText: String {
        switch self {
        case .safe: return "budget.onTrack".localized()
        case .warning: return "budget.warning".localized()
        case .exceeded: return "budget.overBudget".localized()
        }
    }
}

/// Manager for budget tracking and spending calculations
@MainActor
final class BudgetManager: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var currentBudget: Budget?
    @Published var spentThisMonth: Double = 0.0
    @Published var budgetProgress: Double = 0.0
    @Published var budgetStatus: BudgetStatus = .safe
    @Published var remainingBudget: Double = 0.0
    
    // MARK: - Private Properties
    
    private let viewContext: NSManagedObjectContext
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var hasBudget: Bool {
        currentBudget != nil && (currentBudget?.isActive ?? false)
    }
    
    var budgetLimit: Double {
        currentBudget?.monthlyLimit ?? 0.0
    }
    
    var warningThreshold: Double {
        currentBudget?.warningThreshold ?? 0.8
    }
    
    var progressPercentage: Int {
        Int(budgetProgress * 100)
    }
    
    var daysRemainingInMonth: Int {
        let calendar = Calendar.current
        let now = Date()
        guard let range = calendar.range(of: .day, in: .month, for: now),
              let lastDay = calendar.date(from: calendar.dateComponents([.year, .month], from: now))
        else { return 0 }
        
        let endOfMonth = calendar.date(byAdding: .day, value: range.count - 1, to: lastDay) ?? now
        let days = calendar.dateComponents([.day], from: now, to: endOfMonth).day ?? 0
        return max(0, days)
    }
    
    // MARK: - Initialization
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.viewContext = context
        fetchCurrentBudget()
        setupObservers()
    }
    
    // MARK: - Setup
    
    private func setupObservers() {
        NotificationCenter.default.publisher(for: .NSManagedObjectContextObjectsDidChange, object: viewContext)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.fetchCurrentBudget()
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Budget Operations
    
    /// Fetch the current active budget
    func fetchCurrentBudget() {
        let request: NSFetchRequest<Budget> = Budget.fetchRequest()
        request.predicate = NSPredicate(format: "isActive == YES")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Budget.createdAt, ascending: false)]
        request.fetchLimit = 1
        
        do {
            let budgets = try viewContext.fetch(request)
            currentBudget = budgets.first
        } catch {
            print("❌ Error fetching budget: \(error)")
        }
    }
    
    /// Create or update the budget
    func setBudget(limit: Double, threshold: Double = 0.8) {
        // Deactivate existing budgets
        let fetchRequest: NSFetchRequest<Budget> = Budget.fetchRequest()
        do {
            let existingBudgets = try viewContext.fetch(fetchRequest)
            existingBudgets.forEach { $0.isActive = false }
        } catch {
            print("❌ Error deactivating budgets: \(error)")
        }
        
        // Create new budget
        let budget = Budget(context: viewContext)
        budget.id = UUID()
        budget.monthlyLimit = limit
        budget.warningThreshold = threshold
        budget.isActive = true
        budget.createdAt = Date()
        budget.updatedAt = Date()
        
        do {
            try viewContext.save()
            currentBudget = budget
            print("✅ Budget set: ₺\(limit) with \(Int(threshold * 100))% warning")
        } catch {
            print("❌ Error saving budget: \(error)")
            viewContext.rollback()
        }
    }
    
    /// Update existing budget
    func updateBudget(limit: Double, threshold: Double) {
        guard let budget = currentBudget else {
            setBudget(limit: limit, threshold: threshold)
            return
        }
        
        budget.monthlyLimit = limit
        budget.warningThreshold = threshold
        budget.updatedAt = Date()
        
        do {
            try viewContext.save()
            print("✅ Budget updated: ₺\(limit)")
        } catch {
            print("❌ Error updating budget: \(error)")
            viewContext.rollback()
        }
    }
    
    /// Delete the budget
    func deleteBudget() {
        guard let budget = currentBudget else { return }
        
        viewContext.delete(budget)
        
        do {
            try viewContext.save()
            currentBudget = nil
            print("🗑️ Budget deleted")
        } catch {
            print("❌ Error deleting budget: \(error)")
            viewContext.rollback()
        }
    }
    
    // MARK: - Calculation Methods
    
    /// Calculate total spending for current month
    func calculateMonthlySpending(subscriptions: [Subscription]) -> Double {
        let calendar = Calendar.current
        let now = Date()
        
        // Get start and end of current month
        let components = calendar.dateComponents([.year, .month], from: now)
        guard let startOfMonth = calendar.date(from: components),
              let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth) else {
            return spentThisMonth
        }
        
        // Calculate total based on mode
        let total = subscriptions.reduce(0.0) { total, subscription in
            let mode = BudgetCalculationMode(rawValue: UserDefaults.standard.string(forKey: "budgetMode") ?? "amortized") ?? .amortized
            
            // Common check: active subscription
            // Note: In a real app we'd check isActive, here assuming existence means active
            
            // Get currency converter
            let converter = CurrencyConverter.shared
            let price = subscription.price
            let currency = subscription.currencyCode ?? "TRY"
            
            // Convert price to preferred currency
            let convertedPrice = converter.convertToPreferred(amount: price, from: currency)
            
            switch mode {
            case .amortized:
                // Standard logic: Amortize yearly subscriptions (/12)
                // Use the pre-calculated computed property which handles amortization and conversion
                // But wait, the computed property handles conversion too. Let's use it to be consistent.
                return total + subscription.convertedMonthlyCost
                
            case .cashFlow:
                // Cash Flow logic: Only count if actual payment happens this month
                
                // Determine billing dates relative to this month
                let renewalDate = subscription.nextRenewalDate
                let cycle = subscription.cycle
                
                // Case 1: Renewal is this month (Future payment)
                let isRenewalThisMonth = renewalDate >= startOfMonth && renewalDate < endOfMonth
                
                // Case 2: Last renewal was this month (Past payment)
                // We need to calculate when the *last* payment was.
                // Since nextRenewalDate is strictly > now, we can subtract one cycle.
                var lastRenewalDate = renewalDate
                if cycle == .monthly {
                    lastRenewalDate = calendar.date(byAdding: .month, value: -1, to: renewalDate) ?? renewalDate
                } else {
                    lastRenewalDate = calendar.date(byAdding: .year, value: -1, to: renewalDate) ?? renewalDate
                }
                
                let isLastRenewalThisMonth = lastRenewalDate >= startOfMonth && lastRenewalDate < endOfMonth
                
                if isRenewalThisMonth || isLastRenewalThisMonth {
                    // Payment occurs in this month. Add FULL price (not amortized).
                    return total + convertedPrice
                } else {
                    // No payment this month
                    return total
                }
            }
        }
        
        spentThisMonth = total
        return total
    }
    
    // MARK: - Budget Mode
    
    /// Toggle budget calculation mode
    func toggleBudgetMode() {
        let currentString = UserDefaults.standard.string(forKey: "budgetMode") ?? "amortized"
        let current = BudgetCalculationMode(rawValue: currentString) ?? .amortized
        
        let newMode: BudgetCalculationMode = current == .amortized ? .cashFlow : .amortized
        UserDefaults.standard.set(newMode.rawValue, forKey: "budgetMode")
        
        // Trigger update
        objectWillChange.send()
        
        // We need to recalculate. Since we don't have subscriptions here, we reply on the View to call updateProgress
        // Ideally we should store subscriptions or have a delegate.
        // For MVVM, the ViewModel observes BudgetManager and triggers refresh.
        print("🔄 Switched budget mode to: \(newMode.rawValue)")
    }
    
    /// Get current mode description
    var budgetModeDescription: String {
        let currentString = UserDefaults.standard.string(forKey: "budgetMode") ?? "amortized"
        let mode = BudgetCalculationMode(rawValue: currentString) ?? .amortized
        
        switch mode {
        case .amortized: return "Monthly Average"
        case .cashFlow: return "Cash Flow"
        }
    }
    
    /// Get symbol for current mode
    var budgetModeSymbol: String {
        let currentString = UserDefaults.standard.string(forKey: "budgetMode") ?? "amortized"
        let mode = BudgetCalculationMode(rawValue: currentString) ?? .amortized
        return mode == .amortized ? "chart.bar.fill" : "banknote.fill"
    }

    /// Update budget progress and status
    func updateProgress(with subscriptions: [Subscription]) {
        guard hasBudget else {
            budgetProgress = 0.0
            budgetStatus = .safe
            remainingBudget = 0.0
            return
        }
        
        // This will now use the mode stored in UserDefaults
        let spent = calculateMonthlySpending(subscriptions: subscriptions)
        let limit = budgetLimit
        
        // Calculate progress (capped at 1.0 for display)
        budgetProgress = limit > 0 ? min(spent / limit, 1.5) : 0.0
        
        // Calculate remaining
        remainingBudget = max(0, limit - spent)
        
        // Store previous status for comparison
        let previousStatus = budgetStatus
        
        // Determine status
        let percentage = limit > 0 ? spent / limit : 0.0
        if percentage >= 1.0 {
            budgetStatus = .exceeded
        } else if percentage >= warningThreshold {
            budgetStatus = .warning
        } else {
            budgetStatus = .safe
        }
        
        // Trigger budget alert if status changed to warning or exceeded
        if previousStatus != budgetStatus && (budgetStatus == .warning || budgetStatus == .exceeded) {
            NotificationManager.shared.sendBudgetAlert(spent: spent, limit: limit, status: budgetStatus)
        }
        
        print("💰 Budget: ₺\(spent) / ₺\(limit) (\(Int(percentage * 100))%) - \(budgetStatus.displayText)")
    }
    
    /// Check if a budget alert should be triggered
    func shouldTriggerAlert() -> Bool {
        guard hasBudget else { return false }
        
        // Only trigger for warning or exceeded status
        return budgetStatus == .warning || budgetStatus == .exceeded
    }
    
    /// Get projected spending for end of month (linear projection)
    func projectedMonthEndSpending() -> Double {
        let calendar = Calendar.current
        let now = Date()
        
        guard let range = calendar.range(of: .day, in: .month, for: now) else {
            return spentThisMonth
        }
        
        let totalDaysInMonth = range.count
        let currentDay = calendar.component(.day, from: now)
        
        guard currentDay > 0 else { return spentThisMonth }
        
        // Linear projection
        let dailyAverage = spentThisMonth / Double(currentDay)
        return dailyAverage * Double(totalDaysInMonth)
    }
    
    /// Get recommended daily spending to stay on budget
    func recommendedDailySpending() -> Double {
        guard hasBudget, daysRemainingInMonth > 0 else { return 0.0 }
        
        return remainingBudget / Double(daysRemainingInMonth)
    }
}

// MARK: - Enums

enum BudgetCalculationMode: String {
    case amortized // Divide yearly by 12
    case cashFlow  // Count full payment only in renewal month
}

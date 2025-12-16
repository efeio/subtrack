//
//  SubscriptionViewModel.swift
//  SubTrack
//
//  ViewModel handling subscription data operations and business logic.
//

import Foundation
import CoreData
import Combine

/// ViewModel for managing subscription data and operations.
/// Follows MVVM pattern, handling all business logic separate from views.
@MainActor
final class SubscriptionViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    /// All subscriptions sorted by next renewal date (soonest first).
    @Published var subscriptions: [Subscription] = []
    
    /// Total monthly cost across all subscriptions.
    @Published var totalMonthlyExpenses: Double = 0.0
    
    /// Loading state for async operations.
    @Published var isLoading: Bool = false
    
    /// Error message for display (nil if no error).
    @Published var errorMessage: String?
    
    // MARK: - Private Properties
    
    private let viewContext: NSManagedObjectContext
    private let notificationManager = NotificationManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    /// Shared currency formatter for performance optimization
    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return formatter
    }()
    
    /// Formatted total monthly expenses with currency.
    var formattedTotalMonthlyExpenses: String {
        return CurrencyPreference.shared.format(totalMonthlyExpenses)
    }
    
    /// Total yearly expenses (monthly × 12).
    var totalYearlyExpenses: Double {
        totalMonthlyExpenses * 12
    }
    
    /// Formatted total yearly expenses with currency.
    var formattedTotalYearlyExpenses: String {
        return CurrencyPreference.shared.format(totalYearlyExpenses)
    }
    
    /// Whether there are any subscriptions.
    var hasSubscriptions: Bool {
        !subscriptions.isEmpty
    }
    
    /// Count of subscriptions.
    var subscriptionCount: Int {
        subscriptions.count
    }
    
    // MARK: - Payment Calendar
    
    /// Subscriptions with renewals in the next 30 days, sorted by renewal date.
    var upcomingPayments: [Subscription] {
        let calendar = Calendar.current
        let now = Date()
        let thirtyDaysLater = calendar.date(byAdding: .day, value: 30, to: now) ?? now
        
        return subscriptions.filter { subscription in
            let renewalDate = subscription.nextRenewalDate
            return renewalDate >= now && renewalDate <= thirtyDaysLater
        }
        .sorted { $0.nextRenewalDate < $1.nextRenewalDate }
    }
    
    /// Groups upcoming payments by date sections (Today, Tomorrow, This Week, This Month).
    var groupedPayments: [(section: String, payments: [Subscription])] {
        let calendar = Calendar.current
        let now = calendar.startOfDay(for: Date())
        
        var groups: [String: [Subscription]] = [
            "calendar.today".localized(): [],
            "calendar.tomorrow".localized(): [],
            "calendar.thisWeek".localized(): [],
            "calendar.thisMonth".localized(): []
        ]
        
        for subscription in upcomingPayments {
            let renewalDate = calendar.startOfDay(for: subscription.nextRenewalDate)
            let daysDifference = calendar.dateComponents([.day], from: now, to: renewalDate).day ?? 0
            
            switch daysDifference {
            case 0:
                groups["calendar.today".localized()]?.append(subscription)
            case 1:
                groups["calendar.tomorrow".localized()]?.append(subscription)
            case 2...7:
                groups["calendar.thisWeek".localized()]?.append(subscription)
            case 8...30:
                groups["calendar.thisMonth".localized()]?.append(subscription)
            default:
                break
            }
        }
        
        // Return in display order, filtering out empty sections
        return [
            ("calendar.today".localized(), groups["calendar.today".localized()] ?? []),
            ("calendar.tomorrow".localized(), groups["calendar.tomorrow".localized()] ?? []),
            ("calendar.thisWeek".localized(), groups["calendar.thisWeek".localized()] ?? []),
            ("calendar.thisMonth".localized(), groups["calendar.thisMonth".localized()] ?? [])
        ].filter { !$0.payments.isEmpty }
    }
    
    /// Returns a relative date label for a subscription (e.g., "Today", "3 days")
    func relativeDateLabel(for subscription: Subscription) -> String {
        let calendar = Calendar.current
        let now = calendar.startOfDay(for: Date())
        let renewalDate = calendar.startOfDay(for: subscription.nextRenewalDate)
        let daysDifference = calendar.dateComponents([.day], from: now, to: renewalDate).day ?? 0
        
        switch daysDifference {
        case 0:
            return "Today"
        case 1:
            return "Tomorrow"
        case 2...7:
            return "\(daysDifference) days"
        default:
            let formatter = DateFormatter()
            formatter.dateFormat = "d MMM"
            return formatter.string(from: subscription.nextRenewalDate)
        }
    }
    
    
    // MARK: - Initialization
    
    /// Initialize the ViewModel with a managed object context.
    /// - Parameter context: The CoreData managed object context.
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.viewContext = context
        setupObservers()
        fetchSubscriptions()
    }
    
    // MARK: - Setup
    
    /// Sets up observers for Core Data changes
    private func setupObservers() {
        // Observe changes using Combine
        NotificationCenter.default.publisher(for: .NSManagedObjectContextObjectsDidChange, object: viewContext)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.fetchSubscriptions()
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - CRUD Operations
    
    /// Fetches all subscriptions from CoreData and updates published properties.
    func fetchSubscriptions() {
        let request: NSFetchRequest<Subscription> = Subscription.fetchRequest()
        
        // Sort by next renewal date (handled in memory since it's a computed property)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Subscription.startDate, ascending: true)]
        
        do {
            let results = try viewContext.fetch(request)
            
            // Sort by next renewal date (computed property)
            subscriptions = results.sorted { $0.nextRenewalDate < $1.nextRenewalDate }
            
            // Calculate total monthly expenses
            calculateTotalMonthlyExpenses()
            
            // Clear any previous error
            errorMessage = nil
            
        } catch {
            errorMessage = "Failed to fetch subscriptions: \(error.localizedDescription)"
            print("❌ Fetch error: \(error)")
        }
    }
    
    /// Adds a new subscription to CoreData.
    /// - Parameters:
    ///   - name: Subscription name.
    ///   - price: Cost per billing cycle.
    ///   - cycle: Billing frequency.
    ///   - startDate: First billing date.
    ///   - iconName: SF Symbol name for the icon.
    ///   - currencyCode: Optional currency code.
    func addSubscription(
        name: String,
        price: Double,
        cycle: BillingCycle,
        startDate: Date,
        iconName: String,
        category: SubscriptionCategory = .other,
        currencyCode: String? = nil
    ) {
        isLoading = true
        
        let subscription = Subscription.create(
            in: viewContext,
            name: name,
            price: price,
            cycle: cycle,
            startDate: startDate,
            iconName: iconName,
            category: category,
            currencyCode: currencyCode
        )
        
        do {
            try viewContext.save()
            
            // Schedule notification for the new subscription
            notificationManager.scheduleRenewalReminder(for: subscription)
            
            // Refresh the list
            fetchSubscriptions()
            
            print("✅ Added subscription: \(name)")
            
        } catch {
            // Rollback on error
            viewContext.rollback()
            errorMessage = "Failed to save subscription: \(error.localizedDescription)"
            print("❌ Save error: \(error)")
        }
        
        isLoading = false
    }
    
    /// Updates an existing subscription.
    /// - Parameters:
    ///   - subscription: The subscription to update.
    ///   - name: New name.
    ///   - price: New price.
    ///   - cycle: New billing cycle.
    ///   - startDate: New start date.
    ///   - iconName: New icon name.
    func updateSubscription(
        _ subscription: Subscription,
        name: String,
        price: Double,
        cycle: BillingCycle,
        startDate: Date,
        iconName: String,
        category: SubscriptionCategory,
        currencyCode: String? = nil
    ) {
        isLoading = true
        
        subscription.name = name
        subscription.price = price
        subscription.billingCycle = cycle.rawValue
        subscription.startDate = startDate
        subscription.iconName = iconName
        subscription.category = category.rawValue
        
        // Update currency if provided
        if let currencyCode = currencyCode {
            subscription.currencyCode = currencyCode
        }
        
        do {
            try viewContext.save()
            
            // Force immediate refresh
            viewContext.refreshAllObjects()
            
            // Reschedule notification with new renewal date
            notificationManager.cancelNotification(for: subscription)
            notificationManager.scheduleRenewalReminder(for: subscription)
            
            // Refresh the list and force UI update
            fetchSubscriptions()
            objectWillChange.send()
            
            print("✅ Updated subscription: \(name)")
            
        } catch {
            viewContext.rollback()
            errorMessage = "Failed to update subscription: \(error.localizedDescription)"
            print("❌ Update error: \(error)")
        }
        
        isLoading = false
    }
    
    /// Deletes a subscription from CoreData.
    /// - Parameter subscription: The subscription to delete.
    func deleteSubscription(_ subscription: Subscription) {
        // Cancel any pending notification first
        notificationManager.cancelNotification(for: subscription)
        
        let name = subscription.name ?? "Unknown"
        
        viewContext.delete(subscription)
        
        do {
            try viewContext.save()
            
            // Refresh the list
            fetchSubscriptions()
            
            print("🗑️ Deleted subscription: \(name)")
            
        } catch {
            viewContext.rollback()
            errorMessage = "Failed to delete subscription: \(error.localizedDescription)"
            print("❌ Delete error: \(error)")
        }
    }
    
    /// Deletes subscriptions at the specified offsets (for swipe-to-delete).
    /// - Parameter offsets: IndexSet of subscriptions to delete.
    func deleteSubscriptions(at offsets: IndexSet) {
        for index in offsets {
            let subscription = subscriptions[index]
            deleteSubscription(subscription)
        }
    }
    
    // MARK: - Private Helpers
    
    /// Calculates the total monthly expenses from all subscriptions.
    /// Converts each subscription to user's preferred currency before summing.
    private func calculateTotalMonthlyExpenses() {
        totalMonthlyExpenses = subscriptions.reduce(0) { $0 + $1.convertedMonthlyCost }
    }
    
    /// Refreshes subscriptions from the context (useful after iCloud sync).
    func refresh() {
        viewContext.refreshAllObjects()
        fetchSubscriptions()
        
        // Reschedule all notifications
        notificationManager.rescheduleAllReminders(for: subscriptions)
    }
}

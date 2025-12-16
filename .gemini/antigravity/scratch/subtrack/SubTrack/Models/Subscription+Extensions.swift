//
//  Subscription+Extensions.swift
//  SubTrack
//
//  Extension providing computed properties and helper enums for Subscription entity.
//

import Foundation
import CoreData

// MARK: - Billing Cycle Enum

/// Represents the billing frequency for a subscription.
enum BillingCycle: String, CaseIterable, Identifiable {
    case monthly = "Monthly"
    case yearly = "Yearly"
    
    var id: String { rawValue }
    
    /// Display name for the billing cycle.
    var displayName: String {
        switch self {
        case .monthly: return "subscription.monthly".localized()
        case .yearly: return "subscription.yearly".localized()
        }
    }
    
    /// Number of months in this billing cycle.
    var monthCount: Int {
        switch self {
        case .monthly: return 1
        case .yearly: return 12
        }
    }
}

// MARK: - Subscription Extension

extension Subscription {
    
    // MARK: - Computed Properties
    
    /// The billing cycle as a typed enum (defaults to monthly if invalid).
    var cycle: BillingCycle {
        BillingCycle(rawValue: billingCycle ?? "Monthly") ?? .monthly
    }
    
    /// The category as a typed enum (defaults to other if invalid).
    var subscriptionCategory: SubscriptionCategory {
        SubscriptionCategory(rawValue: category ?? "Other") ?? .other
    }
    
    /// Calculates the next renewal date based on start date and billing cycle.
    /// Finds the next occurrence of the billing date that is in the future.
    var nextRenewalDate: Date {
        guard let start = startDate else { return Date() }
        
        let calendar = Calendar.current
        let now = Date()
        
        // Determine the interval based on billing cycle
        let component: Calendar.Component = cycle == .yearly ? .year : .month
        
        // Start from the original start date and keep adding intervals
        // until we find a date that's in the future
        var nextDate = start
        
        while nextDate <= now {
            guard let next = calendar.date(byAdding: component, value: 1, to: nextDate) else {
                return nextDate
            }
            nextDate = next
        }
        
        return nextDate
    }
    
    
    /// Returns the monthly cost of this subscription.
    /// For yearly subscriptions, divides by 12 to get monthly equivalent.
    var monthlyCost: Double {
        switch cycle {
        case .monthly:
            return price
        case .yearly:
            return price / 12.0
        }
    }
    
    
    /// Returns the monthly cost converted to user's preferred currency
    nonisolated var convertedMonthlyCost: Double {
        let monthly = monthlyCost
        let currency = currencyCode ?? "TRY"
        
        // Get preferred currency from UserDefaults (thread-safe)
        let preferredCurrency = UserDefaults.standard.string(forKey: "selectedCurrency") ?? "TRY"
        
        // If already in preferred currency, return as is
        if currency == preferredCurrency {
            return monthly
        }
        
        // Get exchange rates from UserDefaults (thread-safe)
        guard let rates = UserDefaults.standard.dictionary(forKey: "exchangeRates") as? [String: Double] else {
            return monthly
        }
        
        // Exchange rates format: 1 TRY = X foreign currency
        // Example: "USD": 0.0235 means 1 TRY = 0.0235 USD
        
        // Convert source currency to TRY first
        var amountInTRY: Double
        if currency == "TRY" {
            amountInTRY = monthly
        } else {
            // Source is foreign currency, convert to TRY
            guard let sourceRate = rates[currency] else { return monthly }
            // If 1 TRY = 0.0235 USD, then 1 USD = 1/0.0235 TRY
            amountInTRY = monthly / sourceRate
        }
        
        // Convert TRY to target currency
        if preferredCurrency == "TRY" {
            return amountInTRY
        } else {
            guard let targetRate = rates[preferredCurrency] else { return monthly }
            // 1 TRY = targetRate in preferred currency
            return amountInTRY * targetRate
        }
    }



    
    /// Days until the next renewal date.
    var daysUntilRenewal: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: nextRenewalDate))
        return components.day ?? 0
    }
    
    // MARK: - Static Formatters (Performance Optimization)
    
    /// Shared currency formatter to avoid repeated instantiation
    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return formatter
    }()
    
    /// Shared date formatter to avoid repeated instantiation
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        // Use app's selected language for date formatting
        if let languageCode = UserDefaults.standard.string(forKey: "selectedLanguage") {
            formatter.locale = Locale(identifier: languageCode)
        }
        return formatter
    }()
    
    /// Formatted price string with currency.
    var formattedPrice: String {
        let selectedCurrency = UserDefaults.standard.string(forKey: "selectedCurrency") ?? "TRY"
        Self.currencyFormatter.currencyCode = currencyCode ?? selectedCurrency
        return Self.currencyFormatter.string(from: NSNumber(value: price)) ?? "$\(price)"
    }
    
    /// Formatted monthly cost string with currency.
    var formattedMonthlyCost: String {
        let selectedCurrency = UserDefaults.standard.string(forKey: "selectedCurrency") ?? "TRY"
        Self.currencyFormatter.currencyCode = currencyCode ?? selectedCurrency
        return Self.currencyFormatter.string(from: NSNumber(value: monthlyCost)) ?? "$\(monthlyCost)"
    }
    
    /// Formatted next renewal date for display.
    var formattedNextRenewalDate: String {
        Self.dateFormatter.string(from: nextRenewalDate)
    }
    
    /// Short description of when the subscription renews.
    var renewalDescription: String {
        let days = daysUntilRenewal
        switch days {
        case 0:
            return "subscription.renewToday".localized()
        case 1:
            return "subscription.renewTomorrow".localized()
        case 2...7:
            return String(format: NSLocalizedString("subscription.renewInDays", comment: ""), days)
        default:
            return formattedNextRenewalDate
        }
    }
    
    // MARK: - Convenience Initializer
    
    /// Creates a new Subscription with all required fields populated.
    /// - Parameters:
    ///   - context: The managed object context.
    ///   - name: Subscription name.
    ///   - price: Cost per billing cycle.
    ///   - cycle: Billing frequency.
    ///   - startDate: First billing date.
    ///   - iconName: SF Symbol name for the icon.
    ///   - currencyCode: Optional currency code (defaults to user's locale).
    static func create(
        in context: NSManagedObjectContext,
        name: String,
        price: Double,
        cycle: BillingCycle,
        startDate: Date,
        iconName: String,
        category: SubscriptionCategory = .other,
        currencyCode: String? = nil
    ) -> Subscription {
        let subscription = Subscription(context: context)
        subscription.id = UUID()
        subscription.name = name
        subscription.price = price
        subscription.billingCycle = cycle.rawValue
        subscription.startDate = startDate
        subscription.iconName = iconName
        subscription.category = category.rawValue
        let selectedCurrency = UserDefaults.standard.string(forKey: "selectedCurrency") ?? "TRY"
        subscription.currencyCode = currencyCode ?? selectedCurrency
        subscription.createdAt = Date()
        return subscription
    }
}

// MARK: - Available Icons

/// Collection of SF Symbol icons available for subscription icons.
struct SubscriptionIcons {
    static let available: [(symbol: String, label: String)] = [
        ("tv.fill", "Streaming"),
        ("music.note", "Music"),
        ("gamecontroller.fill", "Gaming"),
        ("icloud.fill", "Cloud"),
        ("newspaper.fill", "News"),
        ("book.fill", "Books"),
        ("film.fill", "Movies"),
        ("cart.fill", "Shopping"),
        ("car.fill", "Transport"),
        ("house.fill", "Home"),
        ("heart.fill", "Health"),
        ("briefcase.fill", "Work"),
        ("graduationcap.fill", "Education"),
        ("fork.knife", "Food"),
        ("creditcard.fill", "Finance"),
        ("envelope.fill", "Email"),
        ("phone.fill", "Phone"),
        ("wifi", "Internet"),
        ("lock.shield.fill", "Security"),
        ("star.fill", "Premium")
    ]
    
    /// Default icon for new subscriptions.
    static let defaultIcon = "star.fill"
}

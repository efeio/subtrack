//
//  NotificationManager.swift
//  SubTrack
//
//  Singleton manager for handling local notification permissions and scheduling.
//

import Foundation
import UserNotifications

/// Manages local notifications for subscription renewal reminders.
/// Schedules notifications to fire 1 day before each subscription's renewal date.
@MainActor
final class NotificationManager: ObservableObject {
    
    // MARK: - Singleton
    
    /// Shared singleton instance.
    static let shared = NotificationManager()
    
    // MARK: - Published Properties
    
    /// Current authorization status for notifications.
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    
    // MARK: - Private Properties
    
    private let notificationCenter = UNUserNotificationCenter.current()
    
    // MARK: - Initialization
    
    private init() {
        Task {
            await checkAuthorizationStatus()
        }
    }
    
    // MARK: - Authorization
    
    /// Requests notification permissions from the user.
    /// Should be called on app launch to prompt for permissions.
    func requestAuthorization() async {
        do {
            let granted = try await notificationCenter.requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            
            await checkAuthorizationStatus()
            
            if granted {
                print("✅ Notification permissions granted")
            } else {
                print("⚠️ Notification permissions denied")
            }
        } catch {
            print("❌ Error requesting notification permissions: \(error.localizedDescription)")
        }
    }
    
    /// Checks and updates the current authorization status.
    func checkAuthorizationStatus() async {
        let settings = await notificationCenter.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }
    
    // MARK: - Scheduling
    
    /// Schedules a renewal reminder notification for a subscription.
    /// The notification fires 1 day before the next renewal date.
    /// - Parameter subscription: The subscription to schedule a reminder for.
    func scheduleRenewalReminder(for subscription: Subscription) {
        guard authorizationStatus == .authorized else {
            print("⚠️ Notifications not authorized, skipping schedule")
            return
        }
        
        guard let subscriptionId = subscription.id,
              let subscriptionName = subscription.name else {
            print("❌ Invalid subscription data, cannot schedule notification")
            return
        }
        
        // Calculate the notification date (1 day before renewal)
        let renewalDate = subscription.nextRenewalDate
        let calendar = Calendar.current
        
        guard let notificationDate = calendar.date(byAdding: .day, value: -1, to: renewalDate) else {
            print("❌ Could not calculate notification date")
            return
        }
        
        // Don't schedule if the notification date is in the past
        guard notificationDate > Date() else {
            print("ℹ️ Notification date is in the past, skipping schedule for \(subscriptionName)")
            return
        }
        
        // Create notification content
        let content = UNMutableNotificationContent()
        content.title = "notification.renewal.title".localized()
        content.body = String(format: "notification.renewal.body".localized(), subscriptionName)
        content.sound = .default
        content.badge = 1
        
        // Add subscription ID to userInfo for potential handling
        content.userInfo = ["subscriptionId": subscriptionId.uuidString]
        
        // Create date components trigger for the notification
        let triggerComponents = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: notificationDate
        )
        
        // Set to 9 AM on the notification day for a reasonable reminder time
        var adjustedComponents = triggerComponents
        adjustedComponents.hour = 9
        adjustedComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: adjustedComponents,
            repeats: false
        )
        
        // Create the request with a unique identifier
        let request = UNNotificationRequest(
            identifier: notificationIdentifier(for: subscriptionId),
            content: content,
            trigger: trigger
        )
        
        // Schedule the notification
        notificationCenter.add(request) { error in
            if let error = error {
                print("❌ Error scheduling notification: \(error.localizedDescription)")
            } else {
                print("✅ Scheduled reminder for \(subscriptionName) on \(notificationDate)")
            }
        }
    }
    
    /// Cancels any pending notification for a subscription.
    /// - Parameter subscription: The subscription to cancel notifications for.
    func cancelNotification(for subscription: Subscription) {
        guard let subscriptionId = subscription.id else { return }
        
        let identifier = notificationIdentifier(for: subscriptionId)
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
        
        print("🗑️ Cancelled notification for subscription: \(subscription.name ?? "Unknown")")
    }
    
    /// Cancels all pending notifications.
    func cancelAllNotifications() {
        notificationCenter.removeAllPendingNotificationRequests()
        print("🗑️ Cancelled all pending notifications")
    }
    
    /// Reschedules notifications for all provided subscriptions.
    /// Useful for refreshing reminders after app launch or data sync.
    /// - Parameter subscriptions: Array of subscriptions to schedule reminders for.
    func rescheduleAllReminders(for subscriptions: [Subscription]) {
        // First, cancel all existing notifications
        cancelAllNotifications()
        
        // Then schedule fresh reminders for each subscription
        for subscription in subscriptions {
            scheduleRenewalReminder(for: subscription)
        }
        
        print("✅ Rescheduled \(subscriptions.count) subscription reminders")
    }
    
    // MARK: - Helpers
    
    /// Generates a unique notification identifier for a subscription.
    /// - Parameter subscriptionId: The subscription's UUID.
    /// - Returns: A unique string identifier.
    private func notificationIdentifier(for subscriptionId: UUID) -> String {
        "subscription_renewal_\(subscriptionId.uuidString)"
    }
    
    /// Clears the app badge count.
    func clearBadge() {
        Task {
            do {
                try await notificationCenter.setBadgeCount(0)
            } catch {
                print("❌ Error clearing badge: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Weekly Summary
    
    /// Schedules a weekly summary notification
    /// - Parameter subscriptions: All active subscriptions to summarize
    func scheduleWeeklySummary(for subscriptions: [Subscription]) {
        let prefs = NotificationPreferences.shared
        
        guard prefs.weeklySummaryEnabled, authorizationStatus == .authorized else {
            // Cancel if disabled
            notificationCenter.removePendingNotificationRequests(withIdentifiers: ["weekly_summary"])
            return
        }
        
        // Get upcoming payments for next 7 days
        let calendar = Calendar.current
        let now = Date()
        let weekLater = calendar.date(byAdding: .day, value: 7, to: now) ?? now
        
        let upcomingPayments = subscriptions.filter { subscription in
            let renewalDate = subscription.nextRenewalDate
            return renewalDate >= now && renewalDate <= weekLater
        }.sorted { $0.nextRenewalDate < $1.nextRenewalDate }
        
        // Calculate total
        let total = upcomingPayments.reduce(0.0) { $0 + $1.price }
        
        // Create content
        let content = UNMutableNotificationContent()
        content.title = "notification.weeklySummary.title".localized()
        
        if upcomingPayments.isEmpty {
            content.body = "notification.weeklySummary.none".localized()
        } else {
            let count = upcomingPayments.count
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = CurrencyPreference.shared.selectedCurrency.rawValue
            let totalFormatted = formatter.string(from: NSNumber(value: total)) ?? "₺\(total)"
            
            content.body = String(format: "notification.weeklySummary.body".localized(), count, totalFormatted)
        }
        
        content.sound = .default
        
        // Create weekly trigger
        var components = DateComponents()
        components.weekday = prefs.weeklySummaryDay == 7 ? 1 : prefs.weeklySummaryDay + 1 // Adjust for Calendar weekday
        components.hour = prefs.weeklySummaryHour
        components.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        
        let request = UNNotificationRequest(
            identifier: "weekly_summary",
            content: content,
            trigger: trigger
        )
        
        let dayName = prefs.weeklySummaryDayName
        let timeFormatted = prefs.weeklySummaryTimeFormatted
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("❌ Error scheduling weekly summary: \(error.localizedDescription)")
            } else {
                print("✅ Scheduled weekly summary for \(dayName) at \(timeFormatted)")
            }
        }
    }
    
    // MARK: - Monthly Report
    
    /// Schedules a monthly report notification
    /// - Parameters:
    ///   - spent: Total spent this month
    ///   - budget: Monthly budget limit (optional)
    func scheduleMonthlyReport(spent: Double, budget: Double?) {
        let prefs = NotificationPreferences.shared
        
        guard prefs.monthlyReportEnabled, authorizationStatus == .authorized else {
            notificationCenter.removePendingNotificationRequests(withIdentifiers: ["monthly_report"])
            return
        }
        
        // Create content
        let content = UNMutableNotificationContent()
        content.title = "notification.monthlyReport.title".localized()
        
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = CurrencyPreference.shared.selectedCurrency.rawValue
        let spentFormatted = formatter.string(from: NSNumber(value: spent)) ?? "₺\(spent)"
        
        if let budget = budget {
            let budgetFormatted = formatter.string(from: NSNumber(value: budget)) ?? "₺\(budget)"
            let percentage = Int((spent / budget) * 100)
            content.body = String(format: "notification.monthlyReport.body".localized(), spentFormatted, budgetFormatted, percentage)
        } else {
            content.body = String(format: "notification.monthlyReport.nobudget".localized(), spentFormatted)
        }
        
        content.sound = .default
        
        // Trigger on the 1st of every month at 10 AM
        var components = DateComponents()
        components.day = prefs.monthlyReportDay
        components.hour = 10
        components.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        
        let request = UNNotificationRequest(
            identifier: "monthly_report",
            content: content,
            trigger: trigger
        )
        
        let reportDay = prefs.monthlyReportDay
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("❌ Error scheduling monthly report: \(error.localizedDescription)")
            } else {
                print("✅ Scheduled monthly report for day \(reportDay)")
            }
        }
    }
    
    // MARK: - Budget Alerts
    
    /// Sends an immediate budget alert notification
    /// - Parameters:
    ///   - spent: Amount spent
    ///   - limit: Budget limit
    ///   - status: Budget status
    func sendBudgetAlert(spent: Double, limit: Double, status: BudgetStatus) {
        let prefs = NotificationPreferences.shared
        
        guard prefs.budgetAlertsEnabled, authorizationStatus == .authorized else {
            return
        }
        
        let content = UNMutableNotificationContent()
        
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = CurrencyPreference.shared.selectedCurrency.rawValue
        let spentFormatted = formatter.string(from: NSNumber(value: spent)) ?? "₺\(spent)"
        let limitFormatted = formatter.string(from: NSNumber(value: limit)) ?? "₺\(limit)"
        
        switch status {
        case .warning:
            content.title = "notification.budgetAlert.warning".localized()
            let percentage = Int((spent / limit) * 100)
            content.body = String(format: "notification.budgetAlert.warningBody".localized(), percentage, spentFormatted, limitFormatted)
        case .exceeded:
            content.title = "notification.budgetAlert.exceeded".localized()
            let over = spent - limit
            let overFormatted = formatter.string(from: NSNumber(value: over)) ?? "₺\(over)"
            content.body = String(format: "notification.budgetAlert.exceededBody".localized(), overFormatted, spentFormatted, limitFormatted)
        case .safe:
            return // Don't send alert for safe status
        }
        
        content.sound = .default
        content.interruptionLevel = status == .exceeded ? .critical : .timeSensitive
        
        // Immediate trigger
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "budget_alert_\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("❌ Error sending budget alert: \(error.localizedDescription)")
            } else {
                print("✅ Sent budget alert: \(status.displayText)")
            }
        }
    }
}

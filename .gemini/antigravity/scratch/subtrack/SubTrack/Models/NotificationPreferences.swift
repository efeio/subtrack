//
//  NotificationPreferences.swift
//  SubTrack
//
//  User preferences for notification settings.
//

import Foundation

/// User preferences for various notification types
@MainActor
final class NotificationPreferences: ObservableObject {
    
    // MARK: - Singleton
    
    static let shared = NotificationPreferences()
    
    // MARK: - Published Properties
    
    /// Enable renewal reminders (X days before)
    @Published var renewalRemindersEnabled: Bool {
        didSet {
            UserDefaults.standard.set(renewalRemindersEnabled, forKey: "renewalRemindersEnabled")
        }
    }
    
    /// Days before renewal to send reminder
    @Published var renewalReminderDays: Int {
        didSet {
            UserDefaults.standard.set(renewalReminderDays, forKey: "renewalReminderDays")
        }
    }
    
    /// Enable weekly summary notifications
    @Published var weeklySummaryEnabled: Bool {
        didSet {
            UserDefaults.standard.set(weeklySummaryEnabled, forKey: "weeklySummaryEnabled")
        }
    }
    
    /// Day of week for weekly summary (1 = Monday, 7 = Sunday)
    @Published var weeklySummaryDay: Int {
        didSet {
            UserDefaults.standard.set(weeklySummaryDay, forKey: "weeklySummaryDay")
        }
    }
    
    /// Hour for weekly summary (0-23)
    @Published var weeklySummaryHour: Int {
        didSet {
            UserDefaults.standard.set(weeklySummaryHour, forKey: "weeklySummaryHour")
        }
    }
    
    /// Enable budget alert notifications
    @Published var budgetAlertsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(budgetAlertsEnabled, forKey: "budgetAlertsEnabled")
        }
    }
    
    /// Enable monthly report notifications
    @Published var monthlyReportEnabled: Bool {
        didSet {
            UserDefaults.standard.set(monthlyReportEnabled, forKey: "monthlyReportEnabled")
        }
    }
    
    /// Day of month for monthly report (1-28)
    @Published var monthlyReportDay: Int {
        didSet {
            UserDefaults.standard.set(monthlyReportDay, forKey: "monthlyReportDay")
        }
    }
    
    // MARK: - Initialization
    
    private init() {
        // Load saved preferences or use defaults
        self.renewalRemindersEnabled = UserDefaults.standard.object(forKey: "renewalRemindersEnabled") as? Bool ?? true
        self.renewalReminderDays = UserDefaults.standard.object(forKey: "renewalReminderDays") as? Int ?? 1
        self.weeklySummaryEnabled = UserDefaults.standard.object(forKey: "weeklySummaryEnabled") as? Bool ?? true
        self.weeklySummaryDay = UserDefaults.standard.object(forKey: "weeklySummaryDay") as? Int ?? 2 // Monday
        self.weeklySummaryHour = UserDefaults.standard.object(forKey: "weeklySummaryHour") as? Int ?? 9
        self.budgetAlertsEnabled = UserDefaults.standard.object(forKey: "budgetAlertsEnabled") as? Bool ?? true
        self.monthlyReportEnabled = UserDefaults.standard.object(forKey: "monthlyReportEnabled") as? Bool ?? true
        self.monthlyReportDay = UserDefaults.standard.object(forKey: "monthlyReportDay") as? Int ?? 1
    }
    
    // MARK: - Helper Methods
    
    /// Reset all preferences to defaults
    func resetToDefaults() {
        renewalRemindersEnabled = true
        renewalReminderDays = 1
        weeklySummaryEnabled = true
        weeklySummaryDay = 2
        weeklySummaryHour = 9
        budgetAlertsEnabled = true
        monthlyReportEnabled = true
        monthlyReportDay = 1
    }
    
    /// Get weekday name for weekly summary
    var weeklySummaryDayName: String {
        let calendar = Calendar.current
        let weekdaySymbols = calendar.weekdaySymbols
        // Calendar weekdays: 1=Sunday, 2=Monday, etc.
        // Our storage: 1=Monday, 7=Sunday
        let index = weeklySummaryDay == 7 ? 0 : weeklySummaryDay
        return weekdaySymbols[index]
    }
    
    /// Get formatted time for weekly summary
    var weeklySummaryTimeFormatted: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        let calendar = Calendar.current
        var components = DateComponents()
        components.hour = weeklySummaryHour
        components.minute = 0
        if let date = calendar.date(from: components) {
            return formatter.string(from: date)
        }
        return "\(weeklySummaryHour):00"
    }
}

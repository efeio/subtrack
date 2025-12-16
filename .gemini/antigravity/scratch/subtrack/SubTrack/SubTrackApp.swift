//
//  SubTrackApp.swift
//  SubTrack
//
//  Main app entry point for SubTrack subscription tracker.
//

import SwiftUI

/// Main application struct conforming to App protocol.
/// Manages app lifecycle, persistence, and notification permissions.
@main
struct SubTrackApp: App {
    
    // MARK: - Properties
    
    /// Shared persistence controller for CoreData + CloudKit
    let persistenceController = PersistenceController.shared
    
    /// Notification manager for handling local notifications
    @StateObject private var notificationManager = NotificationManager.shared
    
    @Environment(\.scenePhase) private var scenePhase
    
    // MARK: - Body
    
    init() {
        // Run comprehensive tests on launch in Debug configuration
        #if DEBUG
        Task { @MainActor in
            TestManager.shared.runAllTests()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .task {
                    // Initialize currency converter to load exchange rates
                    _ = CurrencyConverter.shared
                    
                    // Request notification permissions on first launch
                    await notificationManager.requestAuthorization()
                    
                    // Clear badge when app launches
                    notificationManager.clearBadge()
                    
                    // Note: Auto-update disabled - using default exchange rates
                    // CurrencyConverter.shared.autoUpdateIfNeeded()
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    // Clear badge when app becomes active
                    if newPhase == .active {
                        notificationManager.clearBadge()
                    }
                }
        }
    }
}


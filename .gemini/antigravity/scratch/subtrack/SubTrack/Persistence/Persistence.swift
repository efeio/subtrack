//
//  Persistence.swift
//  SubTrack
//
//  CoreData + CloudKit persistence controller for subscription tracking.
//

import CoreData

/// Main persistence controller managing CoreData stack with CloudKit sync.
/// Uses NSPersistentCloudKitContainer for automatic iCloud synchronization.
final class PersistenceController {
    
    // MARK: - Shared Instance
    
    /// Shared singleton instance for app-wide data access.
    static let shared = PersistenceController()
    
    // MARK: - Preview Instance
    
    /// Preview instance with sample data for SwiftUI Previews.
    /// Uses an in-memory store to avoid persisting preview data.
    @MainActor
    static let preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let viewContext = controller.container.viewContext
        
        // Create sample subscriptions for preview
        let sampleData: [(String, Double, String, String, Int)] = [
            ("Netflix", 15.99, "tv.fill", "Monthly", -45),
            ("Spotify", 9.99, "music.note", "Monthly", -20),
            ("iCloud+", 2.99, "icloud.fill", "Monthly", -10),
            ("Xbox Game Pass", 14.99, "gamecontroller.fill", "Monthly", -5),
            ("Apple One", 19.95, "apple.logo", "Monthly", -30),
            ("NYT Digital", 4.25, "newspaper.fill", "Monthly", -15)
        ]
        
        for (name, price, icon, cycle, daysAgo) in sampleData {
            let subscription = Subscription(context: viewContext)
            subscription.id = UUID()
            subscription.name = name
            subscription.price = price
            subscription.currencyCode = CurrencyPreference.shared.selectedCurrency.rawValue
            subscription.billingCycle = cycle
            subscription.startDate = Calendar.current.date(byAdding: .day, value: daysAgo, to: Date()) ?? Date()
            subscription.iconName = icon
            subscription.createdAt = Date()
        }
        
        do {
            try viewContext.save()
        } catch {
            // Only fatal in preview - acceptable for development
            let nsError = error as NSError
            fatalError("Preview error \(nsError), \(nsError.userInfo)")
        }
        
        return controller
    }()
    
    // MARK: - Container
    
    /// The CloudKit-enabled persistent container.
    let container: NSPersistentCloudKitContainer
    
    /// Error that occurred during initialization, if any
    private(set) var initializationError: Error?
    
    // MARK: - Initialization
    
    /// Initialize the persistence controller.
    /// - Parameter inMemory: If true, uses an in-memory store (for previews/testing).
    init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "SubTrack")
        
        if inMemory {
            // Use in-memory store for previews and testing
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        } else {
            // Configure for CloudKit sync
            if let description = container.persistentStoreDescriptions.first {
                // Enable CloudKit sync with automatic schema initialization
                description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(
                    containerIdentifier: "iCloud.com.efekoc.subtrack"
                )
                
                // Enable persistent history tracking for CloudKit sync
                description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
                description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
            } else {
                print("⚠️ Warning: Could not retrieve persistent store description")
            }
        }
        
        container.loadPersistentStores { storeDescription, error in
            if let error = error as NSError? {
                // Store error for handling by app
                self.initializationError = error
                
                print("❌ Core Data Error: \(error.localizedDescription)")
                print("Error details: \(error.userInfo)")
                
                // In production, this will be handled by the app
                // showing a user-facing alert with recovery options
            }
        }
        
        // Enable automatic merging of changes from iCloud
        container.viewContext.automaticallyMergesChangesFromParent = true
        
        // Set merge policy to favor store data in case of conflicts
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // Pin to the current query generation for consistent reads
        try? container.viewContext.setQueryGenerationFrom(.current)
    }
    
    /// Check if persistence is ready to use
    var isReady: Bool {
        initializationError == nil
    }
}

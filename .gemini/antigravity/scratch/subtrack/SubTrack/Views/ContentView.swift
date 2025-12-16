//
//  ContentView.swift
//  SubTrack
//
//  Root content view with TabView navigation.
//

import SwiftUI

/// Root content view containing TabView navigation and floating add button
struct ContentView: View {
    
    // MARK: - Environment
    
    @Environment(\.managedObjectContext) private var viewContext
    
    // MARK: - State
    
    @StateObject private var viewModel: SubscriptionViewModel
    @State private var selectedTab = 0
    @State private var showingSettings = false
    
    // MARK: - Initialization
    
    init() {
        // Initialize viewModel as a StateObject - context will be injected via environment
        _viewModel = StateObject(wrappedValue: SubscriptionViewModel(context: PersistenceController.shared.container.viewContext))
    }
    
    // MARK: - Body
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Dashboard Tab
            DashboardView()
                .tabItem {
                    Label("dashboard.title".localized(), systemImage: "list.bullet")
                }
                .tag(0)
            
            // Calendar Tab
            PaymentCalendarView(viewModel: viewModel)
                .tabItem {
                    Label("calendar.title".localized(), systemImage: "calendar")
                }
                .tag(1)
            
            // Analytics Tab
            AnalyticsView(viewModel: viewModel)
                .tabItem {
                    Label("analytics.title".localized(), systemImage: "chart.bar.fill")
                }
                .tag(2)
        }
        .tint(Color.mintGreen)
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

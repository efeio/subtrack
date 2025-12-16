//
//  DashboardView.swift
//  SubTrack
//
//  Main dashboard displaying subscription list and total monthly expenses.
//

import SwiftUI

/// Main dashboard view showing subscription list and total expenses card.
/// Supports swipe-to-delete and navigation to add/edit forms.
struct DashboardView: View {
    
    // MARK: - Environment
    
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.colorScheme) private var colorScheme
    
    // MARK: - State
    
    @StateObject private var viewModel: SubscriptionViewModel
    @StateObject private var budgetManager: BudgetManager
    @StateObject private var currencyPreference = CurrencyPreference.shared
    @State private var showingSettings = false
    @State private var showingBudgetSetup = false
    @State private var showingAddSheet = false // Added for new subscription sheet
    @State private var subscriptionToEdit: Subscription?
    
    // MARK: - Dynamic Type Support
    
    @ScaledMetric(relativeTo: .largeTitle) private var expenseFontSize: CGFloat = 42
    @ScaledMetric(relativeTo: .body) private var cardPadding: CGFloat = 32
    
    // MARK: - Initialization
    
    init() {
        // Initialize StateObject with the shared context
        _viewModel = StateObject(wrappedValue: SubscriptionViewModel())
        _budgetManager = StateObject(wrappedValue: BudgetManager())
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.hasSubscriptions {
                    subscriptionListView
                } else {
                    EmptyStateView()
                }
            }
            .navigationTitle("SubTrack")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(Color.mintGreen)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Button {
                            showingBudgetSetup = true
                        } label: {
                            Image(systemName: budgetManager.hasBudget ? "dollarsign.circle.fill" : "dollarsign.circle")
                                .foregroundStyle(budgetManager.hasBudget ? Color.mintGreen : Color.secondary)
                        }
                        
                        Button {
                            showingAddSheet = true
                        } label: {
                            Image(systemName: "plus")
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.mintGreen)
                        }
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingBudgetSetup) {
                BudgetSetupView(budgetManager: budgetManager)
            }
            .sheet(item: $subscriptionToEdit) { subscription in
                AddSubscriptionView(viewModel: viewModel, subscriptionToEdit: subscription)
            }
            .sheet(isPresented: Binding(
                get: { subscriptionToEdit == nil && showingAddSheet },
                set: { showingAddSheet = $0 }
            )) {
                AddSubscriptionView(viewModel: viewModel)
            }
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                }
            }
            .refreshable {
                viewModel.refresh()
                budgetManager.updateProgress(with: viewModel.subscriptions)
            }
            .onChange(of: viewModel.subscriptions) { _, newValue in
                budgetManager.updateProgress(with: newValue)
            }
            .onAppear {
                budgetManager.updateProgress(with: viewModel.subscriptions)
            }
        }
    }
    
    // MARK: - Subviews
    
    /// Main content view with expense card and subscription list.
    private var subscriptionListView: some View {
        List {
            // Header Section (Total Expenses & Budget)
            Section {
                VStack(spacing: 12) {
                    totalExpensesCard
                    
                    if budgetManager.hasBudget {
                        BudgetProgressCard(budgetManager: budgetManager) {
                            withAnimation {
                                budgetManager.toggleBudgetMode()
                                budgetManager.updateProgress(with: viewModel.subscriptions)
                            }
                        }
                        .onTapGesture {
                            showingBudgetSetup = true
                        }
                    }
                }
                .padding(.bottom, 4) // Slight breathing room before next section
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            
            // Subscriptions List
            Section {
                ForEach(viewModel.subscriptions, id: \.id) { subscription in
                    SubscriptionRowView(subscription: subscription)
                        .onTapGesture {
                            subscriptionToEdit = subscription
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                }
                .onDelete(perform: viewModel.deleteSubscriptions)
            } header: {
                HStack {
                    Text("dashboard.subscriptions".localized())
                    Spacer()
                    Text("\(viewModel.subscriptionCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
        }

        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
             Color.clear.frame(height: 80) // Space for floating button and tab bar overlap
        }
        .environment(\.defaultMinListRowHeight, 60) // Slightly taller rows
    }
    
    /// Card displaying total monthly and yearly expenses with glassmorphism effect.
    private var totalExpensesCard: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // Main monthly total
                VStack(spacing: AdaptiveSize.spacing(8)) {
                    Text("dashboard.monthlyExpenses".localized())
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 2, x: 0, y: 1)
                    
                    Text(viewModel.formattedTotalMonthlyExpenses)
                        .font(.system(size: min(expenseFontSize, 56), weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 3, x: 0, y: 2)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    
                    // Yearly projection
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption)
                        Text("\(viewModel.formattedTotalYearlyExpenses) / \("dashboard.yearlyExpenses".localized())")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
                }
                .padding(.vertical, min(cardPadding, 40))
                .padding(.horizontal, AdaptiveSize.padding(24))
                .frame(maxWidth: .infinity)
                .background {
                    // Glassmorphism effect
                    ZStack {
                        // Base gradient background (more vibrant and translucent)
                        LinearGradient(
                            colors: [
                                Color.mintGreen.opacity(0.5),
                                Color.sageGreen.opacity(0.6)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        
                        // Blur layer for glass effect
                        .background(.ultraThinMaterial)
                        
                        // Additional overlay for depth
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.2),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .modifier(AnimatedBorderModifier())
            }
            .frame(height: min(geometry.size.height, 180))
        }
        .frame(height: 180)
        .padding(.vertical, AdaptiveSize.padding(8))
    }
}

// MARK: - Animated Border Modifier

/// Custom modifier that adds a subtle LED glow border effect
struct AnimatedBorderModifier: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .overlay {
                // İnce beyaz çizgi
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(.white.opacity(0.6), lineWidth: 1)
                
                // Hafif glow
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(.white, lineWidth: 2)
                    .blur(radius: 4)
                    .opacity(0.3)
            }
            // Tek shadow katmanı
            .shadow(color: .white.opacity(0.3), radius: 8, x: 0, y: 0)
    }
}

// MARK: - Preview

#Preview("With Data") {
    DashboardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

#Preview("Empty State") {
    DashboardView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}


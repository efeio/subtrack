//
//  AddSubscriptionView.swift
//  SubTrack
//
//  Form view for adding or editing a subscription.
//

import SwiftUI

/// A form view for creating new subscriptions or editing existing ones.
/// Features input validation and an icon selector.
struct AddSubscriptionView: View {
    
    // MARK: - Environment
    
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Properties
    
    /// ViewModel for data operations.
    @ObservedObject var viewModel: SubscriptionViewModel
    
    /// Existing subscription for edit mode (nil for add mode).
    var subscriptionToEdit: Subscription?
    
    // MARK: - State
    
    @State private var name: String = ""
    @State private var priceText: String = ""
    @State private var billingCycle: BillingCycle = .monthly
    @State private var startDate: Date = Date()
    @State private var selectedIcon: String = SubscriptionIcons.defaultIcon
    @State private var selectedCategory: SubscriptionCategory = .other
    @State private var selectedCurrency: Currency = .tryLira
    
    // MARK: - Computed Properties
    
    /// Whether the form is in edit mode.
    private var isEditMode: Bool {
        subscriptionToEdit != nil
    }
    
    /// Navigation title based on mode.
    private var navigationTitle: String {
        isEditMode ? "subscription.edit".localized() : "subscription.new".localized()
    }
    
    /// Whether the save button should be disabled.
    private var isSaveDisabled: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        priceText.isEmpty ||
        (Double(priceText) ?? 0) <= 0
    }
    
    /// Parsed price value.
    private var price: Double {
        Double(priceText) ?? 0
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Info Section
                Section {
                    TextField("subscription.subscriptionName".localized(), text: $name)
                        .textContentType(.organizationName)
                    
                    HStack {
                        Text(selectedCurrency.symbol)
                            .foregroundStyle(.secondary)
                            .frame(width: 30)
                        
                        TextField("subscription.price".localized(), text: $priceText)
                            .keyboardType(.decimalPad)
                            .onChange(of: priceText) { oldValue, newValue in
                                // Validate and limit price input
                                validatePriceInput(newValue)
                            }
                    }
                    
                    Picker("subscription.currency".localized(), selection: $selectedCurrency) {
                        ForEach(Currency.allCases) { currency in
                            HStack {
                                Text(currency.symbol)
                                Text(currency.displayName)
                            }
                            .tag(currency)
                        }
                    }
                    
                    if let priceValue = Double(priceText), priceValue > 999999 {
                        Text("subscription.maxPrice".localized())
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("subscription.details".localized())
                }
                
                // Billing Cycle Section
                Section {
                    Picker("subscription.billingCycle".localized(), selection: $billingCycle) {
                        ForEach(BillingCycle.allCases) { cycle in
                            Text(cycle.displayName).tag(cycle)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    DatePicker(
                        "subscription.firstBillingDate".localized(),
                        selection: $startDate,
                        displayedComponents: .date
                    )
                } header: {
                    Text("subscription.billing".localized())
                }
                
                // Category Selector Section
                Section {
                    categorySelector
                } header: {
                    Text("subscription.category".localized())
                }
                
                // Icon Selector Section
                Section {
                    iconSelector
                } header: {
                    Text("subscription.icon".localized())
                }
                
                // Monthly Cost Preview
                if price > 0 {
                    Section {
                        HStack {
                            Text("subscription.monthlyCost".localized())
                            Spacer()
                            Text(formattedMonthlyCost)
                                .fontWeight(.semibold)
                                .foregroundStyle(.blue)
                        }
                    } header: {
                        Text("subscription.preview".localized())
                    }
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel".localized()) {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save".localized()) {
                        save()
                    }
                    .disabled(isSaveDisabled)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                loadExistingData()
            }
        }
    }
    
    // MARK: - Subviews
    
    /// Horizontal scrolling category selector.
    private var categorySelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(SubscriptionCategory.allCases) { category in
                    categoryButton(category: category)
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    /// Individual category button in the selector.
    private func categoryButton(category: SubscriptionCategory) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedCategory = category
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.system(size: 16))
                
                Text(category.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(selectedCategory == category ? category.gradient : LinearGradient(colors: [Color.secondary.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
            )
            .foregroundStyle(selectedCategory == category ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(category.displayName)
        .accessibilityAddTraits(selectedCategory == category ? .isSelected : [])
    }
    
    /// Horizontal scrolling icon selector.
    private var iconSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(SubscriptionIcons.available, id: \.symbol) { icon in
                    iconButton(symbol: icon.symbol, label: icon.label)
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    /// Individual icon button in the selector.
    private func iconButton(symbol: String, label: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedIcon = symbol
            }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(selectedIcon == symbol ? Color.mintGreen : Color.secondary.opacity(0.2))
                        .frame(width: AdaptiveSize.iconSize(56), height: AdaptiveSize.iconSize(56))
                    
                    Image(systemName: symbol)
                        .font(.system(size: 24))
                        .foregroundStyle(selectedIcon == symbol ? .white : .primary)
                }
                
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(selectedIcon == symbol ? Color.mintGreen : .secondary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selectedIcon == symbol ? .isSelected : [])
    }
    
    /// Shared currency formatter for performance optimization
    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return formatter
    }()
    
    /// Formatted monthly cost for preview.
    private var formattedMonthlyCost: String {
        let monthlyCost = billingCycle == .yearly ? price / 12 : price
        return selectedCurrency.formatter.string(from: NSNumber(value: monthlyCost)) ?? "\(selectedCurrency.symbol)\(monthlyCost)"
    }
    
    // MARK: - Actions
    
    /// Loads existing subscription data for edit mode.
    private func loadExistingData() {
        guard let subscription = subscriptionToEdit else { return }
        
        name = subscription.name ?? ""
        priceText = String(format: "%.2f", subscription.price)
        billingCycle = subscription.cycle
        startDate = subscription.startDate ?? Date()
        selectedIcon = subscription.iconName ?? SubscriptionIcons.defaultIcon
        selectedCategory = subscription.subscriptionCategory
        
        // Load currency
        if let currencyCode = subscription.currencyCode,
           let currency = Currency(rawValue: currencyCode) {
            selectedCurrency = currency
        }
    }
    
    /// Validates and formats price input
    private func validatePriceInput(_ input: String) {
        // Allow only numbers and one decimal point
        let filtered = input.filter { "0123456789.".contains($0) }
        
        // Ensure only one decimal point
        let components = filtered.components(separatedBy: ".")
        if components.count > 2 {
            priceText = String(input.dropLast())
            return
        }
        
        // Limit decimal places to 2
        if components.count == 2 && components[1].count > 2 {
            priceText = String(input.dropLast())
            return
        }
        
        // Limit maximum value
        if let value = Double(filtered), value > 999999 {
            return // Don't update if exceeds max
        }
        
        priceText = filtered
    }
    
    /// Saves the subscription (creates new or updates existing).
    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let subscription = subscriptionToEdit {
            // Update existing subscription
            viewModel.updateSubscription(
                subscription,
                name: trimmedName,
                price: price,
                cycle: billingCycle,
                startDate: startDate,
                iconName: selectedIcon,
                category: selectedCategory,
                currencyCode: selectedCurrency.rawValue
            )
        } else {
            // Create new subscription
            viewModel.addSubscription(
                name: trimmedName,
                price: price,
                cycle: billingCycle,
                startDate: startDate,
                iconName: selectedIcon,
                category: selectedCategory,
                currencyCode: selectedCurrency.rawValue
            )
        }
        
        dismiss()
    }
}

// MARK: - Preview

#Preview("Add Mode") {
    AddSubscriptionView(
        viewModel: SubscriptionViewModel(
            context: PersistenceController.preview.container.viewContext
        )
    )
}

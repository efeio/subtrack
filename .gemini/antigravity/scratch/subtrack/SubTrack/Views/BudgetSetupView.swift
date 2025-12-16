//
//  BudgetSetupView.swift
//  SubTrack
//
//  View for setting up or editing monthly budget.
//

import SwiftUI

/// View for creating or editing budget settings
struct BudgetSetupView: View {
    
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var budgetManager: BudgetManager
    
    @State private var budgetLimit: String = ""
    @State private var warningThreshold: Double = 0.8
    @State private var showError: Bool = false
    
    var isEditing: Bool {
        budgetManager.hasBudget
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text(CurrencyPreference.shared.selectedCurrency.symbol)
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        
                        TextField("5,000", text: $budgetLimit)
                            .keyboardType(.decimalPad)
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                } header: {
                    Text("budget.monthlyLimit".localized())
                } footer: {
                    Text("budget.limitDescription".localized())
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("\("budget.warningAt".localized()) \(Int(warningThreshold * 100))%")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Spacer()
                            
                            Text(warningAmountText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(value: $warningThreshold, in: 0.5...0.95, step: 0.05)
                            .tint(Color.mintGreen)
                    }
                } header: {
                    Text("budget.warningThreshold".localized())
                } footer: {
                    Text("budget.thresholdDescription".localized())
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(String(format: NSLocalizedString("budget.warningYellow", comment: ""), Int(warningThreshold * 100)), systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        
                        Label("budget.warningRed".localized(), systemImage: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("budget.statusColors".localized())
                }
            }
            .navigationTitle(isEditing ? "budget.edit".localized() : "budget.set".localized())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel".localized()) {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "common.update".localized() : "common.save".localized()) {
                        saveBudget()
                    }
                    .fontWeight(.semibold)
                    .disabled(budgetLimit.isEmpty)
                }
            }
            .alert("budget.invalidAmountTitle".localized(), isPresented: $showError) {
                Button("budget.ok".localized(), role: .cancel) {}
            } message: {
                Text("budget.invalidAmount".localized())
            }
        }
        .onAppear {
            if let budget = budgetManager.currentBudget {
                budgetLimit = String(format: "%.0f", budget.monthlyLimit)
                warningThreshold = budget.warningThreshold
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var warningAmountText: String {
        guard let limit = Double(budgetLimit.replacingOccurrences(of: ",", with: "")) else {
            return "--"
        }
        let warningAmount = limit * warningThreshold
        return "₺\(Int(warningAmount))"
    }
    
    // MARK: - Methods
    
    private func saveBudget() {
        guard let limit = Double(budgetLimit.replacingOccurrences(of: ",", with: "")),
              limit > 0 else {
            showError = true
            return
        }
        
        if isEditing {
            budgetManager.updateBudget(limit: limit, threshold: warningThreshold)
        } else {
            budgetManager.setBudget(limit: limit, threshold: warningThreshold)
        }
        
        dismiss()
    }
}

// MARK: - Preview

#Preview {
    BudgetSetupView(budgetManager: BudgetManager(context: PersistenceController.preview.container.viewContext))
}

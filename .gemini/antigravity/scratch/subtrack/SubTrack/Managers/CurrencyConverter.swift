//
//  CurrencyConverter.swift
//  SubTrack
//
//  Currency conversion service with exchange rate management.
//

import Foundation
import Combine

/// Service for converting between currencies with exchange rate management
@MainActor
final class CurrencyConverter: ObservableObject {
    
    // MARK: - Exchange Rates (⚠️ UPDATE MONTHLY)
    
    /// Last Updated: December 2025
    /// Update these rates monthly before each App Store release
    private let MONTHLY_EXCHANGE_RATES: [String: Double] = [
        "TRY": 1.0,
        "USD": 0.0235,   // 1 TRY = 0.0235 USD (42.55 TRY/$)
        "EUR": 0.0200,   // 1 TRY = 0.0200 EUR (50.00 TRY/€)
        "GBP": 0.0175,   // 1 TRY = 0.0175 GBP (57.14 TRY/£)
        "JPY": 3.65,     // 1 TRY = 3.65 JPY (0.274 TRY/¥)
        "CAD": 0.0323,   // 1 TRY = 0.0323 CAD (30.96 TRY/CA$)
        "AUD": 0.0352,   // 1 TRY = 0.0352 AUD (28.41 TRY/A$)
        "CHF": 0.0187,   // 1 TRY = 0.0187 CHF (53.48 TRY/CHF)
        "CNY": 0.165,    // 1 TRY = 0.165 CNY (6.06 TRY/¥)
        "INR": 2.12,     // 1 TRY = 2.12 INR (0.472 TRY/₹)
        "BRL": 0.128,    // 1 TRY = 0.128 BRL (7.81 TRY/R$)
        "MXN": 0.422,    // 1 TRY = 0.422 MXN (2.37 TRY/Mex$)
        "KRW": 34.58,    // 1 TRY = 34.58 KRW (0.029 TRY/₩)
        "SGD": 0.0303    // 1 TRY = 0.0303 SGD (33.00 TRY/S$)
    ]
    
    // MARK: - Published Properties
    
    /// Exchange rates relative to TRY (Turkish Lira as base)
    @Published var exchangeRates: [String: Double] = [:]
    
    /// Last update timestamp
    @Published var lastUpdated: Date?
    
    /// Base currency for all conversions
    let baseCurrency: String = "TRY"
    
    // MARK: - Singleton
    
    static let shared = CurrencyConverter()
    
    // MARK: - Initialization
    
    private init() {
        loadExchangeRates()
    }
    
    // MARK: - Exchange Rate Management
    
    /// Load exchange rates from UserDefaults or use defaults
    private func loadExchangeRates() {
        if let savedRates = UserDefaults.standard.dictionary(forKey: "exchangeRates") as? [String: Double],
           let savedDate = UserDefaults.standard.object(forKey: "exchangeRatesDate") as? Date {
            exchangeRates = savedRates
            lastUpdated = savedDate
        } else {
            // Default exchange rates (approximate, as of Dec 2024)
            setDefaultRates()
        }
    }
    
    /// Save exchange rates to UserDefaults
    private func saveExchangeRates() {
        UserDefaults.standard.set(exchangeRates, forKey: "exchangeRates")
        UserDefaults.standard.set(Date(), forKey: "exchangeRatesDate")
        lastUpdated = Date()
    }
    
    /// Set default exchange rates (TRY as base = 1.0)
    /// Loads rates from MONTHLY_EXCHANGE_RATES constant
    func setDefaultRates() {
        exchangeRates = MONTHLY_EXCHANGE_RATES
        saveExchangeRates()
        print("✅ Default exchange rates loaded (Last Updated: December 2025)")
    }
    
    /// Manually update a specific exchange rate
    func updateRate(currency: String, rate: Double) {
        exchangeRates[currency] = rate
        saveExchangeRates()
        print("✅ Updated \(currency) rate to \(rate)")
    }
    
    // MARK: - Conversion Methods
    
    /// Convert amount from one currency to another
    /// - Parameters:
    ///   - amount: Amount to convert
    ///   - fromCurrency: Source currency code
    ///   - toCurrency: Target currency code
    /// - Returns: Converted amount
    func convert(amount: Double, from fromCurrency: String, to toCurrency: String) -> Double {
        // Same currency, no conversion needed
        if fromCurrency == toCurrency {
            return amount
        }
        
        guard let fromRate = exchangeRates[fromCurrency],
              let toRate = exchangeRates[toCurrency] else {
            print("⚠️ Missing exchange rate for \(fromCurrency) or \(toCurrency)")
            return amount
        }
        
        // Convert: fromCurrency → TRY → toCurrency
        let amountInTRY = amount / fromRate
        let convertedAmount = amountInTRY * toRate
        
        return convertedAmount
    }
    
    /// Convert to user's preferred currency
    func convertToPreferred(amount: Double, from fromCurrency: String) -> Double {
        let preferredCurrency = CurrencyPreference.shared.selectedCurrency.rawValue
        return convert(amount: amount, from: fromCurrency, to: preferredCurrency)
    }
    
    /// Format amount with conversion display
    /// Example: "$15.00 (₺435.00)"
    func formatWithConversion(
        amount: Double,
        currency: String,
        showConversion: Bool = true
    ) -> String {
        let preferredCurrency = CurrencyPreference.shared.selectedCurrency.rawValue
        
        // Get currency object
        guard let currencyObj = Currency(rawValue: currency) else {
            return "\(amount)"
        }
        
        // Format original amount
        let originalFormatted = currencyObj.formatter.string(from: NSNumber(value: amount)) ?? "\(currencyObj.symbol)\(amount)"
        
        // If same currency or conversion not requested, return original
        if currency == preferredCurrency || !showConversion {
            return originalFormatted
        }
        
        // Convert to preferred currency
        let convertedAmount = convert(amount: amount, from: currency, to: preferredCurrency)
        let convertedFormatted = CurrencyPreference.shared.format(convertedAmount)
        
        return "\(originalFormatted) (\(convertedFormatted))"
    }
    
    /// Get exchange rate between two currencies
    func getExchangeRate(from: String, to: String) -> Double? {
        guard let fromRate = exchangeRates[from],
              let toRate = exchangeRates[to] else {
            return nil
        }
        
        // Rate to convert from 'from' currency to 'to' currency
        return toRate / fromRate
    }
}

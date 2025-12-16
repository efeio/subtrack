//
//  Currency.swift
//  SubTrack
//
//  Currency selection model for user preferences.
//

import Foundation

/// Supported currencies for subscription tracking.
enum Currency: String, CaseIterable, Identifiable, Hashable {
    case usd = "USD"
    case eur = "EUR"
    case gbp = "GBP"
    case tryLira = "TRY"
    case jpy = "JPY"
    case cad = "CAD"
    case aud = "AUD"
    case chf = "CHF"
    case cny = "CNY"
    case inr = "INR"
    case brl = "BRL"
    case mxn = "MXN"
    case krw = "KRW"
    case sgd = "SGD"
    
    var id: String { rawValue }
    
    /// Display name for the currency.
    var displayName: String {
        switch self {
        case .usd: return "US Dollar"
        case .eur: return "Euro"
        case .gbp: return "British Pound"
        case .tryLira: return "Turkish Lira"
        case .jpy: return "Japanese Yen"
        case .cad: return "Canadian Dollar"
        case .aud: return "Australian Dollar"
        case .chf: return "Swiss Franc"
        case .cny: return "Chinese Yuan"
        case .inr: return "Indian Rupee"
        case .brl: return "Brazilian Real"
        case .mxn: return "Mexican Peso"
        case .krw: return "South Korean Won"
        case .sgd: return "Singapore Dollar"
        }
    }
    
    /// Currency symbol.
    var symbol: String {
        let locale = Locale(identifier: localeIdentifier)
        return locale.currencySymbol ?? rawValue
    }
    
    /// Locale identifier for proper formatting.
    var localeIdentifier: String {
        switch self {
        case .usd: return "en_US"
        case .eur: return "de_DE"
        case .gbp: return "en_GB"
        case .tryLira: return "tr_TR"
        case .jpy: return "ja_JP"
        case .cad: return "en_CA"
        case .aud: return "en_AU"
        case .chf: return "de_CH"
        case .cny: return "zh_CN"
        case .inr: return "en_IN"
        case .brl: return "pt_BR"
        case .mxn: return "es_MX"
        case .krw: return "ko_KR"
        case .sgd: return "en_SG"
        }
    }
    
    /// Number formatter for this currency.
    var formatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = rawValue
        formatter.locale = Locale(identifier: localeIdentifier)
        return formatter
    }
}

/// App-wide currency preference manager.
@MainActor
class CurrencyPreference: ObservableObject {
    
    /// Singleton instance.
    static let shared = CurrencyPreference()
    
    /// User's selected currency (stored in UserDefaults).
    @Published var selectedCurrency: Currency {
        didSet {
            UserDefaults.standard.set(selectedCurrency.rawValue, forKey: "selectedCurrency")
        }
    }
    
    private init() {
        // Load from UserDefaults or use TRY as default
        if let savedCurrency = UserDefaults.standard.string(forKey: "selectedCurrency"),
           let currency = Currency(rawValue: savedCurrency) {
            self.selectedCurrency = currency
        } else {
            self.selectedCurrency = .tryLira
        }
    }
    
    /// Format a price with the selected currency.
    func format(_ value: Double) -> String {
        selectedCurrency.formatter.string(from: NSNumber(value: value)) ?? "\(selectedCurrency.symbol)\(value)"
    }
}

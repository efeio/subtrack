//
//  Category.swift
//  SubTrack
//
//  Subscription category system for organization and filtering.
//

import SwiftUI

/// Categories for organizing subscriptions.
enum SubscriptionCategory: String, CaseIterable, Identifiable {
    case entertainment = "Entertainment"
    case work = "Work"
    case health = "Health"
    case education = "Education"
    case shopping = "Shopping"
    case utilities = "Utilities"
    case transport = "Transport"
    case other = "Other"
    
    var id: String { rawValue }
    
    /// Display name for the category.
    var displayName: String {
        switch self {
        case .entertainment: return "category.entertainment".localized()
        case .work: return "category.productivity".localized()
        case .health: return "category.health".localized()
        case .education: return "category.education".localized()
        case .shopping: return "category.shopping".localized()
        case .utilities: return "category.utilities".localized()
        case .transport: return "category.transport".localized()
        case .other: return "category.other".localized()
        }
    }
    
    /// Icon for the category.
    var icon: String {
        switch self {
        case .entertainment: return "tv.fill"
        case .work: return "briefcase.fill"
        case .health: return "heart.fill"
        case .education: return "graduationcap.fill"
        case .shopping: return "cart.fill"
        case .utilities: return "bolt.fill"
        case .transport: return "car.fill"
        case .other: return "star.fill"
        }
    }
    
    /// Color for the category.
    var color: Color {
        switch self {
        case .entertainment: return .red.opacity(0.8)
        case .work: return .sageGreen
        case .health: return .pink.opacity(0.8)
        case .education: return .purple.opacity(0.7)
        case .shopping: return .orange.opacity(0.8)
        case .utilities: return .yellow.opacity(0.8)
        case .transport: return .blue.opacity(0.7)
        case .other: return .gray.opacity(0.7)
        }
    }
    
    /// Gradient for the category.
    var gradient: LinearGradient {
        switch self {
        case .entertainment:
            return LinearGradient(colors: [.red.opacity(0.8), .pink.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .work:
            return LinearGradient(colors: [.sageGreen, .forestGreen], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .health:
            return LinearGradient(colors: [.pink.opacity(0.8), .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .education:
            return LinearGradient(colors: [.indigo.opacity(0.7), .purple.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .shopping:
            return LinearGradient(colors: [.orange.opacity(0.8), .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .utilities:
            return LinearGradient(colors: [.yellow.opacity(0.8), .orange.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .transport:
            return LinearGradient(colors: [.blue.opacity(0.7), .cyan.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .other:
            return LinearGradient(colors: [.gray.opacity(0.7), .secondary.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

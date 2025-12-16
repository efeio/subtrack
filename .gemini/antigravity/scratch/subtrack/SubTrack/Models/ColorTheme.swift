//
//  ColorTheme.swift
//  SubTrack
//
//  App color theme based on mint/sage green palette.
//

import SwiftUI

extension Color {
    
    // MARK: - Primary Colors (Mint/Sage Green Theme)
    
    /// Primary mint green color (#9EC5AB)
    static let mintGreen = Color(red: 158/255, green: 197/255, blue: 171/255)
    
    /// Darker sage green (#4F8172)
    static let sageGreen = Color(red: 79/255, green: 129/255, blue: 114/255)
    
    /// Lighter pastel mint (#C8E6D7)
    static let pastelMint = Color(red: 200/255, green: 230/255, blue: 215/255)
    
    /// Deep forest green for dark accents (#2D5444)
    static let forestGreen = Color(red: 45/255, green: 84/255, blue: 68/255)
    
    // MARK: - Gradients
    
    /// Primary gradient for cards and highlights
    static let primaryGradient = LinearGradient(
        colors: [.mintGreen, .sageGreen],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    /// Subtle background gradient
    static let subtleGradient = LinearGradient(
        colors: [.pastelMint.opacity(0.3), .mintGreen.opacity(0.2)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    /// Icon gradient options
    static func iconGradient(for iconName: String) -> LinearGradient {
        let colors = iconColors(for: iconName)
        return LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    /// Returns gradient colors based on the icon name for visual variety.
    private static func iconColors(for iconName: String) -> [Color] {
        switch iconName {
        case "tv.fill":
            return [.red.opacity(0.6), .pink.opacity(0.5)]
        case "music.note":
            return [.mintGreen.opacity(0.8), .green.opacity(0.6)]
        case "gamecontroller.fill":
            return [.sageGreen.opacity(0.7), .cyan.opacity(0.5)]
        case "icloud.fill":
            return [.gray.opacity(0.6), .sageGreen.opacity(0.5)]
        case "newspaper.fill":
            return [.orange.opacity(0.6), .yellow.opacity(0.5)]
        case "book.fill":
            return [.brown.opacity(0.5), .orange.opacity(0.5)]
        case "film.fill":
            return [.purple.opacity(0.5), .pink.opacity(0.4)]
        case "cart.fill":
            return [.orange.opacity(0.6), .red.opacity(0.5)]
        case "car.fill":
            return [.sageGreen.opacity(0.6), .indigo.opacity(0.5)]
        case "house.fill":
            return [.mintGreen.opacity(0.7), .green.opacity(0.5)]
        case "heart.fill":
            return [.pink.opacity(0.6), .red.opacity(0.5)]
        case "briefcase.fill":
            return [.gray.opacity(0.5), .forestGreen.opacity(0.6)]
        case "graduationcap.fill":
            return [.indigo.opacity(0.5), .purple.opacity(0.5)]
        case "fork.knife":
            return [.orange.opacity(0.5), .brown.opacity(0.5)]
        case "creditcard.fill":
            return [.mintGreen.opacity(0.7), .sageGreen.opacity(0.6)]
        case "envelope.fill":
            return [.sageGreen.opacity(0.6), .purple.opacity(0.5)]
        case "phone.fill":
            return [.mintGreen.opacity(0.6), .cyan.opacity(0.5)]
        case "wifi":
            return [.sageGreen.opacity(0.6), .indigo.opacity(0.5)]
        case "lock.shield.fill":
            return [.yellow.opacity(0.6), .orange.opacity(0.5)]
        default:
            return [.mintGreen.opacity(0.7), .sageGreen.opacity(0.6)]
        }
    }
}

// MARK: - Adaptive Layout Helpers

/// Device size category for adaptive layouts
enum DeviceSizeCategory {
    case compact   // iPhone SE, Mini
    case regular   // iPhone 17
    case large     // iPhone Pro Max
    
    static var current: DeviceSizeCategory {
        let width = UIScreen.main.bounds.width
        switch width {
        case ..<380:
            return .compact
        case 380..<415:
            return .regular
        default:
            return .large
        }
    }
    
    /// Adaptive spacing multiplier
    var spacingMultiplier: CGFloat {
        switch self {
        case .compact: return 0.85
        case .regular: return 1.0
        case .large: return 1.15
        }
    }
    
    /// Adaptive padding multiplier
    var paddingMultiplier: CGFloat {
        switch self {
        case .compact: return 0.8
        case .regular: return 1.0
        case .large: return 1.1
        }
    }
}

/// Adaptive sizing helpers
struct AdaptiveSize {
    
    /// Returns adaptive width based on screen size
    static func width(_ base: CGFloat) -> CGFloat {
        return base * DeviceSizeCategory.current.spacingMultiplier
    }
    
    /// Returns adaptive padding
    static func padding(_ base: CGFloat) -> CGFloat {
        return base * DeviceSizeCategory.current.paddingMultiplier
    }
    
    /// Returns adaptive spacing
    static func spacing(_ base: CGFloat) -> CGFloat {
        return base * DeviceSizeCategory.current.spacingMultiplier
    }
    
    /// Returns adaptive icon size
    static func iconSize(_ base: CGFloat) -> CGFloat {
        switch DeviceSizeCategory.current {
        case .compact: return base * 0.85
        case .regular: return base
        case .large: return base * 1.1
        }
    }
    
    /// Returns adaptive font size
    static func fontSize(_ base: CGFloat) -> CGFloat {
        switch DeviceSizeCategory.current {
        case .compact: return max(base * 0.9, base - 2)
        case .regular: return base
        case .large: return base * 1.05
        }
    }
}

/// View modifier for adaptive padding
struct AdaptivePadding: ViewModifier {
    let edges: Edge.Set
    let value: CGFloat
    
    func body(content: Content) -> some View {
        content.padding(edges, AdaptiveSize.padding(value))
    }
}

extension View {
    /// Applies adaptive padding
    func adaptivePadding(_ edges: Edge.Set = .all, _ value: CGFloat) -> some View {
        modifier(AdaptivePadding(edges: edges, value: value))
    }
}

//
//  SettingsView.swift
//  SubTrack
//
//  Settings screen for app preferences including currency selection.
//

import SwiftUI
import CoreData

/// Settings view for app preferences.
struct SettingsView: View {
    
    // MARK: - Environment
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var currencyPreference = CurrencyPreference.shared
    @ObservedObject private var languageManager = LanguageManager.shared
    
    // MARK: - Core Data
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Subscription.startDate, ascending: true)],
        animation: .default)
    private var subscriptions: FetchedResults<Subscription>
    
    // MARK: - State
    
    @State private var exportURL: URL?
    @State private var showShareSheet = false
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                backgroundLayer
                
                ScrollView {
                    VStack(spacing: 24) {
                        preferencesSection
                        dataManagementSection
                        aboutSection
                    }
                    .padding(20)
                }
            }
            .navigationTitle("settings.title".localized())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.done".localized()) {
                        dismiss()
                    }
                    .foregroundStyle(Color.mintGreen)
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let url = exportURL {
                    ShareSheet(activityItems: [url])
                        .presentationDetents([.medium, .large])
                }
            }
        }
    }
    
    // MARK: - Sections
    
    private var preferencesSection: some View {
        SettingsSection(title: "settings.preferences".localized()) {
            // Currency
            SettingsRow(
                title: "settings.currency".localized(),
                icon: "banknote.fill",
                color: .mintGreen
            ) {
                Picker("", selection: Binding<Currency>(
                    get: { currencyPreference.selectedCurrency },
                    set: { currencyPreference.selectedCurrency = $0 }
                )) {
                    ForEach(Currency.allCases) { currency in
                        Text(currency.rawValue)
                            .tag(currency)
                    }
                }
                .labelsHidden()
                .tint(.secondary)
            }
            
            Divider()
                .padding(.leading, 68)
            
            // Language
            SettingsRow(
                title: "settings.language".localized(),
                icon: "globe",
                color: .blue
            ) {
                Picker("", selection: Binding<AppLanguage>(
                    get: { languageManager.currentLanguage },
                    set: { languageManager.currentLanguage = $0 }
                )) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.nativeName)
                            .tag(language)
                    }
                }
                .labelsHidden()
                .tint(.secondary)
            }
        } footer: {
            Text("settings.currencyDescription".localized())
        }
    }
    
    private var dataManagementSection: some View {
        SettingsSection(title: "settings.dataManagement".localized()) {
            Button {
                exportData()
            } label: {
                SettingsRow(
                    title: "settings.exportCSV".localized(),
                    icon: "square.and.arrow.up.fill",
                    color: .orange
                ) {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } footer: {
            Text("settings.exportDescription".localized())
        }
    }
    
    private var aboutSection: some View {
        SettingsSection(title: "settings.about".localized()) {
            SettingsRow(
                title: "settings.version".localized(),
                icon: "info.circle.fill",
                color: .purple
            ) {
                Text("1.0")
                    .foregroundStyle(.secondary)
            }
            
            Divider()
                .padding(.leading, 68)
            
            SettingsRow(
                title: "settings.build".localized(),
                icon: "hammer.fill",
                color: .white
            ) {
                Text("1")
                    .foregroundStyle(.secondary)
            }
            
            Divider()
                .padding(.leading, 68)
            
            // Privacy Policy Link
            Link(destination: URL(string: "https://efeio.github.io/subtrack/privacy.html")!) {
                SettingsRow(
                    title: "settings.privacyPolicy".localized(),
                    icon: "hand.raised.fill",
                    color: .blue
                ) {
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    
    // MARK: - Background
    
    private var backgroundLayer: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // Ambient glow
            GeometryReader { geometry in
                let glowSize = min(geometry.size.width * 0.8, AdaptiveSize.width(300))
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.mintGreen.opacity(0.08),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: glowSize / 2
                        )
                    )
                    .frame(width: glowSize, height: glowSize)
                    .position(x: geometry.size.width * 0.2, y: geometry.size.height * 0.3)
                
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.blue.opacity(0.06), // Changed from sageGreen to blue to match original intent
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: glowSize / 2
                        )
                    )
                    .frame(width: glowSize, height: glowSize)
                    .position(x: geometry.size.width * 0.8, y: geometry.size.height * 0.7)
            }
        }
    }
    
    // MARK: - Actions
    
    private func exportData() {
        if let url = ExportManager.shared.createCSVFile(from: Array(subscriptions)) {
            exportURL = url
            showShareSheet = true
        }
    }
}

// MARK: - Components

struct SettingsSection<Content: View, Footer: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer
    
    init(title: String, @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer = { EmptyView() }) {
        self.title = title
        self.content = content()
        self.footer = footer()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.secondary)
                .padding(.leading, 12)
            
            VStack(spacing: 0) {
                content
            }
            .padding(.vertical, 8)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.white.opacity(0.1), lineWidth: 1)
            )
            
            footer
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 12)
        }
    }
}

struct SettingsRow<Accessory: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let accessory: Accessory
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon - Fixed to 44x44pt for Apple HIG compliance
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(color.opacity(0.15))
                    .frame(width: 44, height: 44) // Apple HIG minimum
                
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(color)
            }
            
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Spacer()
            
            accessory
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 44) // Ensure minimum touch target height
        .contentShape(Rectangle()) // Full row is tappable
    }
}

// MARK: - ShareSheet Helper

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    let applicationActivities: [UIActivity]? = nil
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - ExportManager

/// Manages exporting application data to various formats (currently CSV).
final class ExportManager {
    
    // MARK: - Singleton
    
    static let shared = ExportManager()
    
    private init() {}
    
    // MARK: - Export Functions
    
    /// Generates a CSV string from the provided subscriptions.
    /// - Parameter subscriptions: Array of Subscription entities to export.
    /// - Returns: A CSV formatted string including header and data.
    func generateCSV(from subscriptions: [Subscription]) -> String {
        var csvString = "Name,Price,Currency,Billing Cycle,Category,Start Date,Next Renewal\n"
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none
        
        for sub in subscriptions {
            let name = cleanForCSV(sub.name ?? "Unknown")
            let price = String(format: "%.2f", sub.price)
            let currency = cleanForCSV(sub.currencyCode ?? "TRY")
            let cycle = cleanForCSV(sub.cycle.displayName)
            let category = cleanForCSV(sub.subscriptionCategory.displayName)
            let startDate = sub.startDate.map { dateFormatter.string(from: $0) } ?? ""
            let renewalDate = dateFormatter.string(from: sub.nextRenewalDate)
            
            let row = "\(name),\(price),\(currency),\(cycle),\(category),\(startDate),\(renewalDate)\n"
            csvString.append(row)
        }
        
        return csvString
    }
    
    /// Generates a temporary URL for the CSV file to be shared.
    /// - Parameter subscriptions: Subscriptions to export.
    /// - Returns: URL to the temporary file.
    func createCSVFile(from subscriptions: [Subscription]) -> URL? {
        let csvData = generateCSV(from: subscriptions)
        let fileName = "SubTrack_Export_\(Date().formatted(date: .numeric, time: .omitted).replacingOccurrences(of: "/", with: "-")).csv"
        
        let fileManager = FileManager.default
        let tempDirectory = fileManager.temporaryDirectory
        let fileURL = tempDirectory.appendingPathComponent(fileName)
        
        do {
            try csvData.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            print("❌ Error writing CSV file: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Helpers
    
    /// Escapes content for CSV format (handling commas and quotes).
    private func cleanForCSV(_ text: String) -> String {
        if text.contains(",") || text.contains("\"") {
            let escaped = text.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return text
    }
}

#Preview {
    SettingsView()
        .preferredColorScheme(.dark)
}

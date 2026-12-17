import SwiftUI
import StoreKit

struct SubscriptionSettingsView: View {
    @State private var manager = SubscriptionManager.shared

    var body: some View {
        List {
            Section {
                Text("Subscription setup")
                    .font(.headline)
                if !manager.isConfigured {
                    Text("Subscriptions are not configured in this build. Journal access and all current features remain available.")
                } else {
                    Text(manager.hasVerifiedSubscription ? "Verified active subscription" : "No verified subscription")
                    Text("Plans renew automatically unless canceled. Prices and billing periods come from the App Store.")
                        .font(.footnote)
                }
            }
            if manager.isConfigured {
                Section("Available plans") {
                    if manager.loading {
                        ProgressView("Loading plans")
                    } else {
                        ForEach(manager.products, id: \.id) { product in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(product.displayName).font(.headline)
                                Text(product.description)
                                if let subscription = product.subscription {
                                    Text(product.displayPrice + " / " + periodLabel(subscription.subscriptionPeriod))
                                        .font(.subheadline.weight(.medium))
                                }
                                Button("Subscribe") { Task { await manager.purchase(product) } }
                                    .disabled(manager.purchasing || manager.hasVerifiedSubscription)
                            }
                        }
                        Button("Refresh plans") { Task { await manager.loadProducts() } }
                    }
                }
                Section("Manage purchases") {
                    Button("Restore purchases") { Task { await manager.restore() } }
                        .disabled(manager.purchasing)
                    if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                        Link("Manage App Store subscriptions", destination: url)
                    }
                    NavigationLink("Privacy policy") { PrivacyPolicyView() }
                    if let url = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                        Link("Apple standard terms of use", destination: url)
                    }
                }
            }
            if let message = manager.message { Section { Text(message) } }
        }
        .navigationTitle("Subscription")
        .task {
            await manager.start()
            await manager.loadProducts()
        }
    }

    private func periodLabel(_ period: Product.SubscriptionPeriod) -> String {
        let label: String
        switch period.unit {
        case .day: label = period.value == 1 ? "day" : "days"
        case .week: label = period.value == 1 ? "week" : "weeks"
        case .month: label = period.value == 1 ? "month" : "months"
        case .year: label = period.value == 1 ? "year" : "years"
        @unknown default: label = "billing periods"
        }
        return "\(period.value) \(label)"
    }
}

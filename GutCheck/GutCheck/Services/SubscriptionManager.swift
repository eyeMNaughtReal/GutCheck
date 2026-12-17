import Foundation
import Observation
import StoreKit

@MainActor
@Observable final class SubscriptionManager {
    static let shared = SubscriptionManager()

    /// Empty in the development build. Only owner-approved App Store Connect
    /// product identifiers may be supplied by release configuration.
    let productIDs: Set<String>
    private(set) var products: [Product] = []
    private(set) var activeProductIDs: Set<String> = []
    private(set) var loading = false
    private(set) var purchasing = false
    private(set) var message: String?
    @ObservationIgnored private var listener: Task<Void, Never>?

    private init() {
        let configured = Bundle.main.object(forInfoDictionaryKey: "GutCheckSubscriptionProductIDs") as? [String] ?? []
        let enabled = Bundle.main.object(forInfoDictionaryKey: "GutCheckEnableSubscriptions") as? Bool == true
        productIDs = enabled ? Set(configured.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }) : []
    }

    var isConfigured: Bool { !productIDs.isEmpty }
    var hasVerifiedSubscription: Bool { !activeProductIDs.isEmpty }

    func start() async {
        guard isConfigured else { return }
        if listener == nil {
            listener = Task { [weak self] in
                for await update in Transaction.updates {
                    guard let self else { return }
                    if case .verified(let transaction) = update,
                       self.productIDs.contains(transaction.productID),
                       transaction.productType == .autoRenewable {
                        await self.refreshEntitlements()
                        await transaction.finish()
                    }
                }
            }
        }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        guard isConfigured else { activeProductIDs = []; return }
        var verified = Set<String>()
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement,
                  productIDs.contains(transaction.productID),
                  transaction.productType == .autoRenewable,
                  transaction.revocationDate == nil,
                  !transaction.isUpgraded else { continue }
            // currentEntitlements includes subscribed and grace-period products.
            // Do not invent an expiration or override StoreKit's renewal state.
            verified.insert(transaction.productID)
        }
        activeProductIDs = verified
    }

    func loadProducts() async {
        guard isConfigured, !loading else { return }
        loading = true
        message = nil
        defer { loading = false }
        do {
            let loaded = try await Product.products(for: Array(productIDs))
            products = loaded.filter { $0.type == .autoRenewable }
                .sorted { $0.displayName < $1.displayName }
            if products.isEmpty { message = "Subscription products are not available." }
        } catch {
            products = []
            message = "Could not load subscription products. Try again later."
        }
        await refreshEntitlements()
    }

    func purchase(_ product: Product) async {
        guard isConfigured, productIDs.contains(product.id), product.type == .autoRenewable,
              !purchasing, !hasVerifiedSubscription else { return }
        purchasing = true
        message = nil
        defer { purchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result,
                      productIDs.contains(transaction.productID) else {
                    message = "The purchase could not be verified."
                    return
                }
                await refreshEntitlements()
                await transaction.finish()
                message = hasVerifiedSubscription ? "Subscription verified." : "Purchase received; subscription status is not yet available."
            case .pending: message = "Purchase is pending approval."
            case .userCancelled: break
            @unknown default: message = "Purchase status is unavailable."
            }
        } catch {
            message = "Purchase could not be completed."
        }
    }

    /// Explicitly initiated by the user, never automatic.
    func restore() async {
        guard isConfigured, !purchasing else { return }
        purchasing = true
        message = nil
        defer { purchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            message = hasVerifiedSubscription ? "Subscription restored." : "No active configured subscription found."
        } catch {
            message = "Could not restore purchases. Please try again."
        }
    }
}

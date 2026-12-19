import Combine
import Foundation
import StoreKit

/// The OpenResponses Pro purchase, with StoreKit 2 (StoreKit reference on developer.apple.com, read 2026-11-21):
/// `Transaction.currentEntitlements` holds one transaction per non-consumable the customer owns and leaves refunded
/// and revoked ones out; `Transaction.updates` delivers purchases made elsewhere (another device, Ask to Buy, a
/// refund), so it is watched from launch; `AppStore.sync()` is Restore Purchases and shows an App Store sign-in, so it
/// runs only when the person taps Restore. A purchase made on iPhone, iPad or Mac covers all three (one bundle ID).
///
/// Promoted on the App Store (3.3): a purchase the person starts on the product page arrives in `PurchaseIntent.intents`
/// and the app completes it ("Supporting promoted Apple In-App Purchases in your app" and the `PurchaseIntent`
/// reference, read 2026-12-18). Apple's guidance followed here: complete it with `purchase(options:)`; hold it while
/// onboarding is open and complete it after; when Pro is already unlocked, don't buy again and say so.
@MainActor
final class ProStore: ObservableObject {
    static let shared = ProStore()

    @Published private(set) var isPro: Bool
    @Published private(set) var product: Product?
    @Published private(set) var isWorking = false
    @Published var message: String?
    /// Set to show the paywall sheet; ContentView presents it.
    @Published var paywall: ProAccess.Feature?

    private var updates: Task<Void, Never>?
    private var intents: Task<Void, Never>?
    /// A purchase started on the App Store while onboarding was open; completed once onboarding ends.
    private(set) var heldPurchase: Product?
    /// Completes a purchase started on the App Store. Apple's article says to call `purchase(options:)` on the
    /// intent's product. Tests replace it: in a test host the App Store's confirmation sheet has no one to confirm
    /// it, and the call never returned (2026-12-18, the run stopped after 45 minutes).
    var completePurchase: (Product) async throws -> Product.PurchaseResult = { try await $0.purchase() }

    /// What to do with a purchase the person started on the App Store.
    enum IntentAction: Equatable {
        /// Not this app's product: nothing to buy.
        case ignore
        /// Pro is already unlocked: don't charge again, show the unlocked sheet.
        case alreadyUnlocked
        /// Onboarding is open: keep it and complete it when onboarding ends.
        case hold
        /// Complete the purchase now.
        case purchase
    }

    /// Pure, so each case is pinned by a test.
    nonisolated static func action(forIntent productID: String, isPro: Bool, onboardingDone: Bool) -> IntentAction {
        guard productID == ProAccess.productID else { return .ignore }
        if isPro { return .alreadyUnlocked }
        return onboardingDone ? .purchase : .hold
    }

    init() {
        isPro = ProAccess.isUnlocked
    }

    /// Called once at launch: listens for transactions and reads the current entitlements.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                await self?.refresh()
            }
        }
        listenForPurchaseIntents()
        Task {
            await refresh()
            await loadProduct()
        }
    }

    /// PurchaseIntent needs iOS 16.4 (the app's minimum is 17.0) and macOS 14.4 (the Mac app's minimum is 14.0).
    private func listenForPurchaseIntents() {
        guard intents == nil else { return }
        if #available(iOS 16.4, macOS 14.4, *) {
            intents = Task { [weak self] in
                for await intent in PurchaseIntent.intents {
                    await self?.receive(intent.product)
                }
            }
        }
    }

    /// A purchase the person started on the App Store's product page.
    func receive(_ product: Product, onboardingDone: Bool? = nil) async {
        await refresh()
        // Read after the refresh: onboarding can finish while it waits, and a purchase held after
        // `.onboardingCompleted` fired would never be completed.
        let onboardingDone = onboardingDone ?? UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        switch Self.action(forIntent: product.id, isPro: isPro, onboardingDone: onboardingDone) {
        case .ignore:
            AppLogger.log("App Store purchase intent for an unknown product \(product.id)", category: .ui, level: .warning)
        case .alreadyUnlocked:
            message = "OpenResponses Pro is already unlocked on this Apple Account, so nothing was charged."
            paywall = .shortcuts
        case .hold:
            heldPurchase = product
            AppLogger.log("App Store purchase held until onboarding ends", category: .ui, level: .info)
        case .purchase:
            await complete(product)
        }
    }

    /// ContentView calls this when onboarding ends; completes a purchase held from the App Store.
    func resumeHeldPurchase() async {
        guard let product = heldPurchase else { return }
        heldPurchase = nil
        await receive(product, onboardingDone: true)
    }

    /// Completes a purchase started on the App Store, then shows the Pro sheet with the result, unless the person
    /// cancelled in the App Store's own sheet.
    private func complete(_ product: Product) async {
        if self.product == nil { self.product = product }
        isWorking = true
        defer { isWorking = false }
        do {
            let result = try await completePurchase(product)
            if case .userCancelled = result { return }
            await handle(result)
        } catch {
            message = "The purchase didn't start: \(error.localizedDescription)"
        }
        paywall = .shortcuts
    }

    func loadProduct() async {
        guard product == nil else { return }
        do {
            product = try await Product.products(for: [ProAccess.productID]).first
        } catch {
            AppLogger.log("Pro product lookup failed: \(error.localizedDescription)", category: .ui, level: .warning)
        }
    }

    /// Re-reads the entitlement from StoreKit and records it for the share extension.
    func refresh() async {
        var entitlements: [ProAccess.Entitlement] = []
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                entitlements.append(.init(productID: transaction.productID, revoked: transaction.revocationDate != nil))
            }
        }
        apply(ProAccess.isEntitled(entitlements))
    }

    func apply(_ unlocked: Bool) {
        isPro = unlocked
        ProAccess.record(unlocked: unlocked)
    }

    /// Handles what `PurchaseAction` returned. Returns true when Pro is now unlocked.
    @discardableResult
    func handle(_ result: Product.PurchaseResult) async -> Bool {
        switch result {
        case .success(.verified(let transaction)):
            await transaction.finish()
            await refresh()
            message = isPro ? nil : "The purchase finished but the App Store didn't confirm it yet. Try Restore Purchases."
        case .success(.unverified(_, let error)):
            message = "The App Store couldn't verify the purchase: \(error.localizedDescription)"
        case .pending:
            message = "The purchase is waiting for approval (Ask to Buy, or a payment check). Pro unlocks as soon as it goes through."
        case .userCancelled:
            message = nil
        @unknown default:
            message = "The App Store returned a result this version doesn't know."
        }
        return isPro
    }

    func restore() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await AppStore.sync()
            await refresh()
            message = isPro ? nil : "No OpenResponses Pro purchase was found for this Apple Account."
        } catch {
            message = "Restore didn't finish: \(error.localizedDescription)"
        }
    }

    func showPaywall(_ feature: ProAccess.Feature) {
        message = nil
        paywall = feature
    }

    /// For a shortcut: Pro is unlocked when the cached state says so, or, when it doesn't, when StoreKit says so
    /// (a purchase on another device that this one hasn't recorded yet).
    static func checkUnlocked() async -> Bool {
        if ProAccess.isUnlocked { return true }
        await shared.refresh()
        return shared.isPro
    }
}

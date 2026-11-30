import Foundation

enum AppConfig {
    static let displayName = "Clean Invoice"
    /// RevenueCat → project → API keys → public App Store key (appl_…)
    static let revenueCatAPIKey = "appl_MGxWePidKJgiwNrwEhEZbBxrEin"
    static let entitlementID = "premium"

    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!   // ⚠️ replace with your privacy policy page
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let appStoreID = "6841076485"   // ⚠️ App Store Connect Apple ID, for the "Rate" link

    static let heroIcon = "sparkles"
    static let heroRotates = false

    // UsageLimiter (only rewarded unlocks are used)
    static let freeActionsPerDay = 0
    static let maxAdBonusPerDay = 3

    /// Free documents (quotes + invoices). A rewarded ad gives one more.
    static let freeDocuments = 3
    static let freeClients = 5

    // Paywall
    static let paywallIcon = "sparkles.rectangle.stack.fill"
    static let paywallTitle = "Win more cleaning jobs"
    static let paywallSubtitle = "Unlimited quotes and invoices, your logo with no watermark, recurring clients and photos. No ads."
    static let demoYearly = ("$79.99", "$1.54")
    static let demoShort = ("Weekly", "$9.99")

    static let premiumFeatures: [(String, String)] = [
        ("doc.text.fill", "Unlimited quotes & invoices"),
        ("checkmark.seal.fill", "Your logo, no watermark"),
        ("repeat", "Recurring clients, auto invoices"),
        ("camera.fill", "Before & after photos on invoices"),
        ("person.2.fill", "Unlimited clients"),
        ("nosign", "No ads"),
    ]
}

/// AdMob unit IDs: Google test IDs in DEBUG, your real IDs in release.
enum AdUnitIDs {
    #if DEBUG
    static let banner       = "ca-app-pub-3940256099942544/2934735716"
    static let interstitial = "ca-app-pub-3940256099942544/4411468910"
    static let rewarded     = "ca-app-pub-3940256099942544/1712485313"
    static let appOpen      = "ca-app-pub-3940256099942544/5575463023"
    #else
    // ⚠️ Create the AdMob app + 4 units, then paste them here (and the app ID in Info.plist → GADApplicationIdentifier).
    static let banner       = ""
    static let interstitial = ""
    static let rewarded     = ""
    static let appOpen      = ""
    #endif
}

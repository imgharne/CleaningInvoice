import Foundation

enum AppConfig {
    static let displayName = "Stitch Price"
    /// RevenueCat → project → API keys → public App Store key (appl_…)
    static let revenueCatAPIKey = "appl_REPLACE_WITH_YOUR_KEY"
    static let entitlementID = "premium"

    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!   // ⚠️ replace with your privacy policy page
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let appStoreID = ""   // ⚠️ App Store Connect Apple ID, for the "Rate" link

    static let heroIcon = "dollarsign.circle.fill"
    static let heroRotates = false

    // UsageLimiter (only rewarded unlocks are used)
    static let freeActionsPerDay = 0
    static let maxAdBonusPerDay = 3

    /// Free documents (quotes + invoices). A rewarded ad gives one more.
    static let freeDocuments = 3
    static let freeClients = 5
    static let freeItems = 5
    static let freeYarns = 5

    // Paywall
    static let paywallIcon = "dollarsign.circle.fill"
    static let paywallTitle = "Get paid what your work is worth"
    static let paywallSubtitle = "Unlimited items, commissions and yarn, sales insights and invoices with your logo. No ads."
    static let demoYearly = ("$39.99", "$0.77")
    static let demoShort = ("Weekly", "$4.99")

    static let premiumFeatures: [(String, String)] = [
        ("tag.fill", "Price unlimited items"),
        ("hand.raised.fill", "Unlimited commissions & quotes"),
        ("chart.bar.fill", "Sales & profit insights"),
        ("basket.fill", "Unlimited yarn stash"),
        ("checkmark.seal.fill", "Your logo, no watermark"),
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

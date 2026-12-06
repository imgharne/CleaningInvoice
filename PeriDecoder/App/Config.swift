import Foundation

enum AppConfig {
    static let displayName = "Peri Decoder"
    /// RevenueCat → project → API keys → public App Store key (appl_…)
    static let revenueCatAPIKey = "appl_REPLACE_WITH_YOUR_KEY"
    static let entitlementID = "premium"

    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!   // ⚠️ replace with your privacy policy page
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let appStoreID = ""   // ⚠️ App Store Connect Apple ID, for the "Rate" link

    static let heroIcon = "sparkles"
    static let heroRotates = false

    // UsageLimiter (only rewarded unlocks are used)
    static let freeActionsPerDay = 0
    static let maxAdBonusPerDay = 6
    /// Free history in charts (days).
    static let freeHistoryDays = 14

    // Paywall
    static let paywallIcon = "sparkles"
    static let paywallTitle = "Finally understand your body"
    static let paywallSubtitle = "Your full symptom history, the triggers behind your bad days and a report your doctor can read in one minute. No ads."
    static let demoYearly = ("$39.99", "$0.77")
    static let demoShort = ("Weekly", "$4.99")

    static let premiumFeatures: [(String, String)] = [
        ("doc.text.fill", "Doctor-ready PDF report"),
        ("sparkles", "Trigger decoder: what makes it worse"),
        ("chart.xyaxis.line", "Unlimited history & cycle insights"),
        ("calendar", "Symptom calendar, month by month"),
        ("bell.badge.fill", "Daily check-in reminders"),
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

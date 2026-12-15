import Foundation

/// Launch options that only change how the demo looks. They never reach a paired app.
public enum DemoOptions {
    /// `-BrievieHideDemoBanner YES` hides the yellow banner, for App Store screenshots. The demo's way out stays
    /// "Ontkoppelen" in Settings.
    public static let hideBannerKey = "BrievieHideDemoBanner"

    /// Reads the launch argument from `defaults` (the argument domain of `UserDefaults.standard`).
    public static func hidesBanner(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: hideBannerKey)
    }
}

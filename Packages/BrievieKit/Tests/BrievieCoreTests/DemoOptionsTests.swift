@testable import BrievieCore
import Foundation
import Testing

/// A launch argument `-Key YES` lands in the argument domain of `UserDefaults`; a throwaway suite stands in for it.
@Suite struct DemoOptionsTests {
    private func defaults(hideBanner: String?) -> UserDefaults {
        let name = "DemoOptionsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        if let hideBanner { defaults.set(hideBanner, forKey: DemoOptions.hideBannerKey) }
        return defaults
    }

    @Test func bannerIsShownByDefault() {
        #expect(DemoOptions.hidesBanner(in: defaults(hideBanner: nil)) == false)
    }

    @Test func launchArgumentHidesTheBanner() {
        #expect(DemoOptions.hidesBanner(in: defaults(hideBanner: "YES")))
    }

    @Test func noKeepsTheBanner() {
        #expect(DemoOptions.hidesBanner(in: defaults(hideBanner: "NO")) == false)
    }
}

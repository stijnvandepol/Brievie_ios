import BrievieCore
import BrievieUI
import SwiftUI

/// What the demo runs on, made when the user taps "Demo bekijken" and dropped when it ends.
struct ActiveDemo {
    let session: DemoSession
    let environment: AppEnvironment

    @MainActor
    init() throws {
        let session = try DemoSession()
        self.session = session
        environment = AppEnvironment.demo(session)
    }
}

/// The paired app on the demo's in-memory servers, under a banner that says so and ends it. Nothing here knows
/// about letters: the screens below are the real ones.
struct DemoRootView: View {
    let demo: ActiveDemo
    let stop: () -> Void

    var body: some View {
        // Above the screens, not an inset over them: the navigation bar then starts below the banner.
        VStack(spacing: 0) {
            if !DemoOptions.hidesBanner() {
                DemoBanner(stop: stop)
            }
            PairedScreen(
                appModel: demo.session.appModel, environment: demo.environment, connection: demo.session.connection
            )
            .id(demo.session.connection.deviceID)
        }
        // "Ontkoppelen" in the settings ends the demo too: it is the same way out.
        .onChange(of: demo.session.appModel.state) { _, state in
            if case .unpaired = state { stop() }
        }
    }
}

/// "Demo": always visible while the demo runs, with the way out. The text stops growing at `xxxLarge`, so the
/// banner never takes half the screen.
private struct DemoBanner: View {
    let stop: () -> Void

    var body: some View {
        AdaptiveStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("demo.banner.title")
                    .font(.subheadline.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text("demo.banner.message")
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button {
                stop()
            } label: {
                Text("demo.banner.stop")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityHint(Text("demo.banner.stop.hint"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemYellow).opacity(0.3).ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) { Divider() }
        // Always-visible chrome: at the accessibility sizes it would take half the screen and stands outside the
        // scrolling content. The screens below still follow the user's size in full.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

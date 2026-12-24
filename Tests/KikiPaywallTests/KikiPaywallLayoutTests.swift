import AppKit
import KikiDesign
@testable import KikiPaywall
import SwiftUI
import Testing

@MainActor
@Suite(.serialized)
struct KikiPaywallLayoutTests {
    private final class Probe: ObservableObject {
        var hero = CGRect.zero
        var feature = CGRect.zero
        var sheet = CGSize.zero
    }

    private static let plans = [
        KikiPaywallPlan(id: "yearly", title: "Yearly", displayPrice: "$9.99", billingDetail: "per year", badge: "Save 30%"),
        KikiPaywallPlan(id: "lifetime", title: "Lifetime", displayPrice: "$24.99", billingDetail: "one-time purchase")
    ]

    private static func frame(_ rect: Binding<CGRect>) -> some View {
        GeometryReader { proxy in
            Color.clear
                .onAppear { rect.wrappedValue = proxy.frame(in: .global) }
                .onChange(of: proxy.frame(in: .global)) { rect.wrappedValue = $0 }
        }
    }

    private struct Fixture: View {
        let probe: Probe
        var layout: KikiPaywallLayout
        @State private var selected = "yearly"
        @State private var hero = CGRect.zero
        @State private var feature = CGRect.zero

        var body: some View {
            KikiPaywallSheet(
                header: KikiPaywallHeaderConfig(title: "Almond Pro", subtitle: "Unlock everything"),
                features: ["More paintings"],
                plans: KikiPaywallLayoutTests.plans,
                selectedPlanID: $selected,
                primary: KikiPaywallActionConfig(title: "Unlock", action: {}),
                secondaryActions: [KikiPaywallActionConfig(title: "Restore", style: .footerLink, action: {})],
                layout: layout
            ) {
                Text("Terms")
            }
            .background(GeometryReader { proxy in
                Color.clear
                    .onAppear { probe.sheet = proxy.size }
                    .onChange(of: proxy.size) { probe.sheet = $0 }
            })
        }
    }

    private func settle<V: View>(_ host: NSHostingView<V>) async {
        for _ in 0..<20 {
            host.layoutSubtreeIfNeeded()
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    /// Source compatibility: the initializers keep their 0.11.0 function types,
    /// so a host that stored `KikiCompactPaywall.init` and the like still compiles.
    /// The assertions are the annotations below; the test only keeps them reachable.
    @Test("Initializers keep their 0.11.0 function types")
    func initializerReferencesKeepTheirTypes() {
        typealias Action = () -> Void
        let compact: (KikiPaywallPresentation, Binding<String>, Color, Bool) -> KikiCompactPaywall =
            KikiCompactPaywall.init
        let onboarding: (KikiPaywallPresentation, Binding<String>, Color) -> KikiOnboardingPaywall =
            KikiOnboardingPaywall.init
        let row: (KikiPaywallPlan, Bool, Color, String?, Bool, Bool, @escaping Action) -> KikiPaywallPlanRow =
            KikiPaywallPlanRow.init
        let sheetShell: (CGFloat, CGFloat, CGFloat, CGFloat, Bool, Action?, () -> Text, () -> Text)
            -> KikiSheetShell<Text, Text> = KikiSheetShell.init
        let sheetShellContentOnly: (CGFloat, CGFloat, CGFloat, CGFloat, Bool, Action?, () -> Text)
            -> KikiSheetShell<Text, EmptyView> = KikiSheetShell.init
        let shell: (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Color, Bool, Action?, () -> Text, () -> Text, () -> Text, () -> Text)
            -> KikiPaywallShell<Text, Text, Text, Text> = KikiPaywallShell.init
        let fixedShell: (CGFloat, CGFloat, CGFloat, Color, Bool, Action?, () -> Text, () -> Text, () -> Text, () -> Text)
            -> KikiPaywallShell<Text, Text, Text, Text> = KikiPaywallShell.init
        let contentShell: (CGFloat, CGFloat, CGFloat, Color, Bool, Action?, () -> Text, () -> Text)
            -> KikiPaywallShell<Text, Text, EmptyView, EmptyView> = KikiPaywallShell.init
        let sheet: (KikiPaywallHeaderConfig, [KikiPaywallStatConfig], [String], [KikiPaywallPlan], Binding<String>,
                    KikiPaywallActionConfig, KikiPaywallActionConfig?, Color, KikiPaywallSheetSize, Bool, Action?,
                    () -> Text) -> KikiPaywallSheet<Text> = KikiPaywallSheet.init
        let sheetActions: (KikiPaywallHeaderConfig, [KikiPaywallStatConfig], [String], [KikiPaywallPlan], Binding<String>,
                           KikiPaywallActionConfig, [KikiPaywallActionConfig], Color, KikiPaywallSheetSize, Bool, Action?)
            -> KikiPaywallSheet<EmptyView> = KikiPaywallSheet.init

        _ = (compact, onboarding, row, sheetShell, sheetShellContentOnly, shell, fixedShell, contentShell, sheet, sheetActions)
    }

    @Test("A trailing closure on the old shapes still binds to onClose and footer")
    func trailingClosuresKeepBinding() {
        // Footer-bearing sheet: the trailing closure is the footer, onClose stays
        // labeled. The annotation fails to compile if it bound to anything else.
        let sheet: KikiPaywallSheet<Text> = KikiPaywallSheet(
            header: KikiPaywallHeaderConfig(title: "T", subtitle: "S"),
            plans: Self.plans,
            selectedPlanID: .constant("yearly"),
            primary: KikiPaywallActionConfig(title: "Go", action: {}),
            onClose: {}
        ) {
            Text("Terms")
        }
        _ = sheet
    }

    @Test("The standard layout is today's paywall")
    func standardLayoutDefaults() {
        let layout = KikiPaywallLayout.standard

        #expect(layout.hero == nil)
        #expect(layout.replacementContent == nil)
        #expect(layout.width == nil)
        #expect(layout.planLayout == .cards)
        #expect(layout.featuresHeading == nil)
    }

    @Test("An edge-to-edge shell header is flush with the top and side edges; content keeps its padding")
    func edgeToEdgeHeader() async {
        struct Fixture: View {
            let probe: Probe
            @State private var shell = CGRect.zero
            @State private var header = CGRect.zero
            @State private var content = CGRect.zero
            var body: some View {
                KikiPaywallShell(headerIsEdgeToEdge: true) {
                    Color.orange.frame(height: 140).background(KikiPaywallLayoutTests.frame($header))
                } content: {
                    Color.blue.frame(height: 60).background(KikiPaywallLayoutTests.frame($content))
                } actions: {
                    Text("Actions")
                } footer: {
                    Text("Footer")
                }
                .background(KikiPaywallLayoutTests.frame($shell))
                .onChange(of: shell) { probe.sheet = $0.size; probe.hero = CGRect(x: header.minX - $0.minX, y: header.minY - $0.minY, width: header.width, height: header.height) }
                .onChange(of: header) { probe.hero = CGRect(x: $0.minX - shell.minX, y: $0.minY - shell.minY, width: $0.width, height: $0.height) }
                .onChange(of: content) { probe.feature = CGRect(x: $0.minX - shell.minX, y: $0.minY - shell.minY, width: $0.width, height: $0.height) }
            }
        }
        let probe = Probe()
        let host = NSHostingView(rootView: Fixture(probe: probe))
        host.frame = CGRect(x: 0, y: 0, width: 600, height: 900)
        await settle(host)

        #expect(abs(probe.hero.minX) < 1)
        #expect(abs(probe.hero.minY) < 1)
        #expect(abs(probe.hero.width - KikiPaywallDefaults.sheetWidth) < 1)
        #expect(abs(probe.hero.height - 140) < 1)
        #expect(abs(probe.feature.minX - KikiPaywallDefaults.sheetPadding) < 1)
        #expect(abs(probe.feature.width - (KikiPaywallDefaults.sheetWidth - 2 * KikiPaywallDefaults.sheetPadding)) < 1)
        #expect(probe.feature.minY > probe.hero.maxY)
    }

    @Test("A hero sheet lays the hero out flush at the sheet's top")
    func heroSheet() async {
        struct HeroSheet: View {
            let probe: Probe
            @State private var selected = "yearly"
            @State private var sheet = CGRect.zero
            @State private var hero = CGRect.zero
            var body: some View {
                KikiPaywallSheet(
                    header: KikiPaywallHeaderConfig(title: "Almond Pro", subtitle: "Unlock everything"),
                    features: ["More paintings"],
                    plans: KikiPaywallLayoutTests.plans,
                    selectedPlanID: $selected,
                    primary: KikiPaywallActionConfig(title: "Unlock", action: {}),
                    layout: KikiPaywallLayout(
                        hero: AnyView(Color.orange.frame(height: 140).background(KikiPaywallLayoutTests.frame($hero))),
                        planLayout: .rows
                    )
                )
                .background(KikiPaywallLayoutTests.frame($sheet))
                .onChange(of: hero) { probe.hero = CGRect(x: $0.minX - sheet.minX, y: $0.minY - sheet.minY, width: $0.width, height: $0.height) }
            }
        }
        let probe = Probe()
        let host = NSHostingView(rootView: HeroSheet(probe: probe))
        host.frame = CGRect(x: 0, y: 0, width: 600, height: 900)
        await settle(host)

        #expect(abs(probe.hero.minX) < 1)
        #expect(abs(probe.hero.minY) < 1)
        #expect(abs(probe.hero.width - KikiPaywallDefaults.sheetWidth) < 1)
        #expect(abs(probe.hero.height - 140) < 1)
    }

    @Test("A width override sizes the sheet")
    func widthOverride() async {
        let probe = Probe()
        let host = NSHostingView(rootView: Fixture(probe: probe, layout: KikiPaywallLayout(width: 420)))
        host.frame = CGRect(x: 0, y: 0, width: 600, height: 800)
        await settle(host)

        #expect(abs(probe.sheet.width - 420) < 1)
    }

    @Test("Replacement content is drawn full-bleed in place of header, features and plans")
    func replacementContent() async {
        let probe = Probe()
        struct Replaced: View {
            let probe: Probe
            @State private var selected = "yearly"
            @State private var frame = CGRect.zero
            var body: some View {
                KikiPaywallSheet(
                    header: KikiPaywallHeaderConfig(title: "Almond Pro", subtitle: "Unlock everything"),
                    features: ["More paintings"],
                    plans: KikiPaywallLayoutTests.plans,
                    selectedPlanID: $selected,
                    primary: KikiPaywallActionConfig(title: "Done", action: {}),
                    layout: KikiPaywallLayout(replacementContent: AnyView(
                        Color.green.frame(height: 90).background(KikiPaywallLayoutTests.frame($frame))
                    ))
                )
                .background(GeometryReader { proxy in
                    Color.clear
                        .onAppear { probe.sheet = proxy.size }
                        .onChange(of: proxy.size) { probe.sheet = $0 }
                })
                .onChange(of: frame) { probe.hero = $0 }
            }
        }
        let host = NSHostingView(rootView: Replaced(probe: probe))
        host.frame = CGRect(x: 0, y: 0, width: 500, height: 800)
        await settle(host)

        #expect(abs(probe.hero.minX) < 1)
        #expect(abs(probe.hero.width - KikiPaywallDefaults.sheetWidth) < 1)
        #expect(abs(probe.hero.height - 90) < 1)
        // Features and plans are not laid out behind the replacement: the sheet
        // keeps the short summary height instead of the purchase height.
        #expect(probe.sheet.height < 380)
    }

    @Test("Ring rows stack at full width and keep one row per plan")
    func ringRowsFillTheWidth() async {
        struct Rows: View {
            let probe: Probe
            @State private var first = CGRect.zero
            @State private var second = CGRect.zero
            var body: some View {
                VStack {
                    KikiPaywallPlanRow(plan: KikiPaywallLayoutTests.plans[0], isSelected: true, style: .ring, onSelect: {})
                        .background(KikiPaywallLayoutTests.frame($first))
                    KikiPaywallPlanRow(plan: KikiPaywallLayoutTests.plans[1], isSelected: false, style: .ring, onSelect: {})
                        .background(KikiPaywallLayoutTests.frame($second))
                }
                .frame(width: 400)
                .onChange(of: first) { probe.hero = $0 }
                .onChange(of: second) { probe.feature = $0 }
            }
        }
        let probe = Probe()
        let host = NSHostingView(rootView: Rows(probe: probe))
        host.frame = CGRect(x: 0, y: 0, width: 400, height: 300)
        await settle(host)

        #expect(abs(probe.hero.width - 400) < 1)
        #expect(abs(probe.feature.width - 400) < 1)
        #expect(probe.feature.minY > probe.hero.maxY)
    }

    @Test("Prominent rows are taller than ring rows and keep the full width")
    func prominentRowsAreTaller() async {
        struct Rows: View {
            let probe: Probe
            @State private var ring = CGRect.zero
            @State private var prominent = CGRect.zero
            var body: some View {
                VStack {
                    KikiPaywallPlanRow(plan: KikiPaywallLayoutTests.plans[1], isSelected: true, style: .ring, onSelect: {})
                        .background(KikiPaywallLayoutTests.frame($ring))
                    KikiPaywallPlanRow(plan: KikiPaywallLayoutTests.plans[1], isSelected: true, style: .prominent, onSelect: {})
                        .background(KikiPaywallLayoutTests.frame($prominent))
                }
                .frame(width: 400)
                .onChange(of: ring) { probe.hero = $0 }
                .onChange(of: prominent) { probe.feature = $0 }
            }
        }
        let probe = Probe()
        let host = NSHostingView(rootView: Rows(probe: probe))
        host.frame = CGRect(x: 0, y: 0, width: 400, height: 300)
        await settle(host)

        #expect(abs(probe.hero.width - 400) < 1)
        #expect(abs(probe.feature.width - 400) < 1)
        #expect(probe.hero.height > 0)
        #expect(probe.feature.height > probe.hero.height + 4)
    }

    @Test("Prominent rows make the sheet's own button taller, not the replacement view's")
    func prominentSheetHeights() async {
        func height(_ layout: KikiPaywallLayout) async -> CGFloat {
            let probe = Probe()
            let host = NSHostingView(rootView: Fixture(probe: probe, layout: layout))
            host.frame = CGRect(x: 0, y: 0, width: 480, height: 900)
            await settle(host)
            return host.fittingSize.height
        }
        func replacement(_ plans: KikiPaywallPlanLayout) -> KikiPaywallLayout {
            KikiPaywallLayout(planLayout: plans, replacementContent: AnyView(Color.green.frame(height: 400)))
        }
        let hero = AnyView(Color.orange.frame(height: 300))
        let rows = await height(KikiPaywallLayout(hero: hero, planLayout: .rows))
        let prominent = await height(KikiPaywallLayout(hero: hero, planLayout: .prominentRows))
        // Both parts must grow: more than the rows alone, more than the button alone.
        func rowHeight(_ style: KikiPaywallPlanRowStyle) -> CGFloat {
            KikiPaywallLayoutTests.plans.map {
                NSHostingView(rootView: KikiPaywallPlanRow(plan: $0, isSelected: true, style: style, onSelect: {}).frame(width: 424)).fittingSize.height
            }.reduce(0, +)
        }
        let rowGrowth = rowHeight(.prominent) - rowHeight(.ring)
        #expect(rowGrowth > 0)
        #expect(prominent - rows > rowGrowth + 4)
        #expect(prominent - rows < rowGrowth + 24)
        let plain = await height(replacement(.rows))
        let owner = await height(replacement(.prominentRows))
        #expect(plain == owner)
    }

    @Test("VoiceOver hears everything a prominent row draws")
    func prominentRowSpokenLabel() {
        let plan = KikiPaywallPlan(id: "y", title: "Yearly", displayPrice: "$9.99", originalPrice: "$19.99",
                                   billingDetail: "per year", badge: "Save 50%", isAvailable: false)
        #expect(KikiPaywallPlanRow.spokenLabel(plan: plan, priceSuffix: "/ year", showsUnavailable: true)
            == "Yearly, Save 50%, Unavailable, $9.99 / year, $19.99")
        #expect(KikiPaywallPlanRow.spokenLabel(plan: Self.plans[1], priceSuffix: nil, showsUnavailable: true)
            == "Lifetime, $24.99")
    }
}

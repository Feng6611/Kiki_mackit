import KikiDesign
import SwiftUI

public struct KikiPaywallSheet<Footer: View>: View {
    private let header: KikiPaywallHeaderConfig
    private let stats: [KikiPaywallStatConfig]
    private let features: [String]
    private let plans: [KikiPaywallPlan]
    @Binding private var selectedPlanID: String
    private let primary: KikiPaywallActionConfig
    private let secondaryActions: [KikiPaywallActionConfig]
    private let tint: Color
    private let size: KikiPaywallSheetSize
    private let showsCloseButton: Bool
    private let layout: KikiPaywallLayout
    private let onClose: (() -> Void)?
    private let footer: Footer

    public init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondary: KikiPaywallActionConfig? = nil,
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        onClose: (() -> Void)? = nil,
        @ViewBuilder footer: () -> Footer
    ) {
        self.init(
            header: header,
            stats: stats,
            features: features,
            plans: plans,
            selectedPlanID: selectedPlanID,
            primary: primary,
            secondary: secondary,
            tint: tint,
            size: size,
            showsCloseButton: showsCloseButton,
            layout: .standard,
            onClose: onClose,
            footer: footer
        )
    }

    /// - Parameter layout: host options for the hero, plan arrangement, width,
    ///   features heading and replacement content. Required, so this overload
    ///   never competes with the one without it.
    public init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondary: KikiPaywallActionConfig? = nil,
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        layout: KikiPaywallLayout,
        onClose: (() -> Void)? = nil,
        @ViewBuilder footer: () -> Footer
    ) {
        self.header = header
        self.stats = stats
        self.features = features
        self.plans = plans
        self._selectedPlanID = selectedPlanID
        self.primary = primary
        self.secondaryActions = secondary.map { [$0] } ?? []
        self.tint = tint
        self.size = size
        self.showsCloseButton = showsCloseButton
        self.layout = layout
        self.onClose = onClose
        self.footer = footer()
    }

    public init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondaryActions: [KikiPaywallActionConfig],
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        onClose: (() -> Void)? = nil,
        @ViewBuilder footer: () -> Footer
    ) {
        self.init(
            header: header,
            stats: stats,
            features: features,
            plans: plans,
            selectedPlanID: selectedPlanID,
            primary: primary,
            secondaryActions: secondaryActions,
            tint: tint,
            size: size,
            showsCloseButton: showsCloseButton,
            layout: .standard,
            onClose: onClose,
            footer: footer
        )
    }

    /// - Parameter layout: host options for the hero, plan arrangement, width,
    ///   features heading and replacement content. Required, so this overload
    ///   never competes with the one without it.
    public init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondaryActions: [KikiPaywallActionConfig],
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        layout: KikiPaywallLayout,
        onClose: (() -> Void)? = nil,
        @ViewBuilder footer: () -> Footer
    ) {
        self.header = header
        self.stats = stats
        self.features = features
        self.plans = plans
        self._selectedPlanID = selectedPlanID
        self.primary = primary
        self.secondaryActions = secondaryActions
        self.tint = tint
        self.size = size
        self.showsCloseButton = showsCloseButton
        self.layout = layout
        self.onClose = onClose
        self.footer = footer()
    }

    public var body: some View {
        if let replacement = layout.replacementContent {
            KikiPaywallShell(
                width: layout.width ?? size.width,
                minimumHeight: min(size.minimumHeight, Self.summaryMinimumHeight),
                idealHeight: min(size.height, Self.summaryMinimumHeight),
                maximumHeight: size.maximumHeight,
                tint: tint,
                showsCloseButton: showsCloseButton,
                headerIsEdgeToEdge: true,
                onClose: onClose
            ) {
                replacement
            } content: {
                EmptyView()
            } actions: {
                actionsView
            } footer: {
                footerView
            }
        } else {
            KikiPaywallShell(
                width: layout.width ?? size.width,
                // Without plan cards (an owner's access summary) the purchase
                // minimum leaves a band of empty space above the action.
                minimumHeight: plans.isEmpty ? min(size.minimumHeight, Self.summaryMinimumHeight) : size.minimumHeight,
                idealHeight: plans.isEmpty ? min(size.height, Self.summaryMinimumHeight) : size.height,
                maximumHeight: size.maximumHeight,
                tint: tint,
                showsCloseButton: showsCloseButton,
                headerIsEdgeToEdge: layout.hero != nil,
                onClose: onClose
            ) {
                if let hero = layout.hero {
                    hero
                } else {
                    KikiPaywallHeader(
                        title: header.title,
                        subtitle: header.subtitle,
                        icon: header.icon
                    )
                }
            } content: {
                contentView
            } actions: {
                actionsView
            } footer: {
                footerView
            }
        }
    }

    private var contentView: some View {
        VStack(spacing: KikiDesignTokens.Spacing.xl) {
            if stats.isEmpty == false {
                KikiPaywallStatsCard(stats: stats)
            }

            if features.isEmpty == false {
                VStack(alignment: .leading, spacing: KikiDesignTokens.Spacing.m) {
                    if let heading = layout.featuresHeading, heading.isEmpty == false {
                        Text(heading)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityAddTraits(.isHeader)
                    }
                    ForEach(features, id: \.self) { feature in
                        KikiPaywallFeatureRow(
                            icon: "checkmark.circle.fill",
                            text: feature
                        )
                    }
                }
            }

            if plans.isEmpty == false {
                planList
            }
        }
    }

    @ViewBuilder
    private var planList: some View {
        switch layout.planLayout {
        case .cards:
            HStack(spacing: KikiDesignTokens.Spacing.l) {
                ForEach(plans) { plan in
                    KikiPaywallPlanCard(
                        plan: plan,
                        isSelected: selectedPlanID == plan.id,
                        tint: tint,
                        reservesBadgeSpace: plans.contains { $0.badge != nil },
                        onSelect: {
                            selectedPlanID = plan.id
                        }
                    )
                }
            }
        case .rows, .prominentRows:
            VStack(spacing: KikiDesignTokens.Spacing.m) {
                ForEach(plans) { plan in
                    KikiPaywallPlanRow(
                        plan: plan,
                        isSelected: selectedPlanID == plan.id,
                        tint: tint,
                        style: layout.planLayout == .prominentRows ? .prominent : .ring,
                        onSelect: {
                            selectedPlanID = plan.id
                        }
                    )
                }
            }
        }
    }

    private var actionsView: some View {
        VStack(spacing: KikiDesignTokens.Spacing.m) {
            Button {
                primary.action()
            } label: {
                KikiPaywallActionLabel(
                    title: primary.title,
                    isLoading: primary.isLoading,
                    tint: tint,
                    // Success and owner views keep the standard button.
                    isProminent: layout.planLayout == .prominentRows && layout.replacementContent == nil && !plans.isEmpty
                )
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(tint)
            .disabled(!primary.isEnabled)
            .keyboardShortcut(.defaultAction)

            ForEach(borderedSecondaryActions) { secondary in
                Button {
                    secondary.action()
                } label: {
                    KikiPaywallActionLabel(
                        title: secondary.title,
                        isLoading: secondary.isLoading,
                        tint: tint
                    )
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(!secondary.isEnabled)
            }
        }
    }

    private var footerView: some View {
        VStack(spacing: KikiDesignTokens.Spacing.m) {
            if footerLinkActions.isEmpty == false {
                HStack(spacing: KikiDesignTokens.Spacing.m) {
                    ForEach(Array(footerLinkActions.enumerated()), id: \.element.id) { index, action in
                        if index > 0 {
                            KikiPaywallDotSeparator()
                        }
                        KikiPaywallLinkActionButton(action: action, tint: tint)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            footer
        }
    }

    static var summaryMinimumHeight: CGFloat { 300 }

    private var borderedSecondaryActions: [KikiPaywallActionConfig] {
        secondaryActions.filter { $0.style == .bordered }
    }

    private var footerLinkActions: [KikiPaywallActionConfig] {
        secondaryActions.filter { $0.style == .footerLink }
    }
}

public extension KikiPaywallSheet where Footer == EmptyView {
    init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondary: KikiPaywallActionConfig? = nil,
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        onClose: (() -> Void)? = nil
    ) {
        self.init(
            header: header,
            stats: stats,
            features: features,
            plans: plans,
            selectedPlanID: selectedPlanID,
            primary: primary,
            secondary: secondary,
            tint: tint,
            size: size,
            showsCloseButton: showsCloseButton,
            layout: .standard,
            onClose: onClose,
            footer: { EmptyView() }
        )
    }

    /// - Parameter layout: host options for the hero, plan arrangement, width,
    ///   features heading and replacement content. Required, so this overload
    ///   never competes with the one without it.
    init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondary: KikiPaywallActionConfig? = nil,
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        layout: KikiPaywallLayout,
        onClose: (() -> Void)? = nil
    ) {
        self.init(
            header: header,
            stats: stats,
            features: features,
            plans: plans,
            selectedPlanID: selectedPlanID,
            primary: primary,
            secondary: secondary,
            tint: tint,
            size: size,
            showsCloseButton: showsCloseButton,
            layout: layout,
            onClose: onClose,
            footer: { EmptyView() }
        )
    }

    init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondaryActions: [KikiPaywallActionConfig],
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        onClose: (() -> Void)? = nil
    ) {
        self.init(
            header: header,
            stats: stats,
            features: features,
            plans: plans,
            selectedPlanID: selectedPlanID,
            primary: primary,
            secondaryActions: secondaryActions,
            tint: tint,
            size: size,
            showsCloseButton: showsCloseButton,
            layout: .standard,
            onClose: onClose,
            footer: { EmptyView() }
        )
    }

    /// - Parameter layout: host options for the hero, plan arrangement, width,
    ///   features heading and replacement content. Required, so this overload
    ///   never competes with the one without it.
    init(
        header: KikiPaywallHeaderConfig,
        stats: [KikiPaywallStatConfig] = [],
        features: [String] = [],
        plans: [KikiPaywallPlan],
        selectedPlanID: Binding<String>,
        primary: KikiPaywallActionConfig,
        secondaryActions: [KikiPaywallActionConfig],
        tint: Color = .accentColor,
        size: KikiPaywallSheetSize = .compact,
        showsCloseButton: Bool = false,
        layout: KikiPaywallLayout,
        onClose: (() -> Void)? = nil
    ) {
        self.init(
            header: header,
            stats: stats,
            features: features,
            plans: plans,
            selectedPlanID: selectedPlanID,
            primary: primary,
            secondaryActions: secondaryActions,
            tint: tint,
            size: size,
            showsCloseButton: showsCloseButton,
            layout: layout,
            onClose: onClose,
            footer: { EmptyView() }
        )
    }
}

import AppKit
import KikiCore
import KikiDesign
import SwiftUI

public struct KikiPaywallPlanCard: View {
    private let plan: KikiPaywallPlan
    private let isSelected: Bool
    private let tint: Color
    private let reservesBadgeSpace: Bool
    private let onSelect: () -> Void

    public init(
        plan: KikiPaywallPlan,
        isSelected: Bool,
        tint: Color = .accentColor,
        reservesBadgeSpace: Bool = false,
        onSelect: @escaping () -> Void
    ) {
        self.plan = plan
        self.isSelected = isSelected
        self.tint = tint
        self.reservesBadgeSpace = reservesBadgeSpace
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            VStack(spacing: KikiDesignTokens.Spacing.m) {
                // Every card in a row keeps the badge's space so the badged one
                // is not taller than its neighbours, which pushed their prices
                // off a shared baseline and ran the row into the actions area.
                if reservesBadgeSpace || plan.badge != nil {
                    Text(plan.badge ?? " ")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, KikiDesignTokens.Spacing.m)
                        .padding(.vertical, KikiDesignTokens.Spacing.xxs)
                        .background(Capsule().fill(tint.opacity(KikiDesignTokens.Opacity.strongFill)))
                        .opacity(plan.badge == nil ? 0 : 1)
                        .accessibilityHidden(plan.badge == nil)
                }

                Text(plan.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(alignment: .firstTextBaseline, spacing: KikiDesignTokens.Spacing.xs) {
                    if let originalPrice = plan.originalPrice {
                        Text(originalPrice)
                            .font(.callout)
                            .strikethrough()
                            .foregroundStyle(.secondary)
                    }
                    Text(plan.displayPrice)
                        .font(.title2.bold())
                        .foregroundStyle(.primary)
                }

                Text(plan.billingDetail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, KikiDesignTokens.Spacing.l)
            .padding(.horizontal, KikiDesignTokens.Spacing.m)
            .background(
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous)
                    .fill(isSelected ? tint.opacity(KikiDesignTokens.Opacity.subtleFill) : Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous)
                    .strokeBorder(
                        isSelected ? tint : Color(nsColor: .separatorColor).opacity(KikiDesignTokens.Separator.mutedOpacity),
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(!plan.isAvailable)
        .opacity(plan.isAvailable ? 1 : KikiDesignTokens.Opacity.disabledContent)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(plan.title), \(plan.displayPrice), \(plan.billingDetail)")
        .accessibilityValue(isSelected
            ? KikiLocalization.string("Selected", module: .module)
            : KikiLocalization.string("Not selected", module: .module))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// How a `KikiPaywallPlanRow` marks the selected plan.
///
/// - `radio`: a drawn radio circle before the title (the original look).
/// - `ring`: no circle. The row shows the plan's detail line under the title;
///   the selected row has a 2-point ring in the tint, the others a hairline.
///   The row is one accessible button that reports the selected trait.
/// - `prominent`: no circle and no border. The selected row is filled with the
///   tint, the others with a neutral fill; title and price are larger and the
///   price carries the tint. Same accessibility as `ring`.
public enum KikiPaywallPlanRowStyle: Sendable {
    case radio
    case ring
    case prominent
}

public struct KikiPaywallPlanRow: View {
    private let plan: KikiPaywallPlan
    private let isSelected: Bool
    private let tint: Color
    private let priceSuffix: String?
    private let showsUnavailablePill: Bool
    private let isDisabled: Bool
    private let style: KikiPaywallPlanRowStyle
    private let onSelect: () -> Void

    public init(
        plan: KikiPaywallPlan,
        isSelected: Bool,
        tint: Color = .accentColor,
        priceSuffix: String? = nil,
        showsUnavailablePill: Bool = true,
        isDisabled: Bool = false,
        onSelect: @escaping () -> Void
    ) {
        self.init(
            plan: plan,
            isSelected: isSelected,
            tint: tint,
            priceSuffix: priceSuffix,
            showsUnavailablePill: showsUnavailablePill,
            isDisabled: isDisabled,
            style: .radio,
            onSelect: onSelect
        )
    }

    /// - Parameter style: how the selection is marked. Required, so this
    ///   overload never competes with the one above.
    public init(
        plan: KikiPaywallPlan,
        isSelected: Bool,
        tint: Color = .accentColor,
        priceSuffix: String? = nil,
        showsUnavailablePill: Bool = true,
        isDisabled: Bool = false,
        style: KikiPaywallPlanRowStyle,
        onSelect: @escaping () -> Void
    ) {
        self.plan = plan
        self.isSelected = isSelected
        self.tint = tint
        self.priceSuffix = priceSuffix
        self.showsUnavailablePill = showsUnavailablePill
        self.isDisabled = isDisabled
        self.style = style
        self.onSelect = onSelect
    }

    public var body: some View {
        switch style {
        case .radio:
            radioRow
        case .ring:
            ringRow
        case .prominent:
            prominentRow
        }
    }

    private var prominentRow: some View {
        Button(action: onSelect) {
            HStack(alignment: .center, spacing: KikiDesignTokens.Spacing.l) {
                VStack(alignment: .leading, spacing: KikiDesignTokens.Spacing.xxs) {
                    HStack(spacing: KikiDesignTokens.Spacing.s) {
                        Text(plan.title)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.primary)

                        if let badge = plan.badge {
                            // The accent pill has the row's own fill and would vanish on it.
                            KikiPaywallPill(text: badge, tone: isSelected ? .neutral : .accent, tint: tint)
                        }

                        if showsUnavailablePill, !plan.isAvailable {
                            KikiPaywallPill(text: "Unavailable", tone: .neutral, tint: tint)
                        }
                    }

                    if plan.billingDetail.isEmpty == false {
                        Text(plan.billingDetail)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(alignment: .firstTextBaseline, spacing: KikiDesignTokens.Spacing.xs) {
                    if let originalPrice = plan.originalPrice {
                        Text(originalPrice)
                            .font(.body)
                            .strikethrough()
                            .foregroundStyle(.secondary)
                    }

                    Text(plan.displayPrice)
                        .font(.title.weight(.semibold))
                        .foregroundStyle(isSelected ? tint : .primary)

                    if let priceSuffix {
                        Text(priceSuffix)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                // A long localized price keeps its line; the detail wraps instead.
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .layoutPriority(1)
            }
            .padding(.horizontal, KikiDesignTokens.Spacing.xl)
            .padding(.vertical, KikiDesignTokens.Spacing.l)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous)
                    .fill(isSelected
                        ? tint.opacity(KikiDesignTokens.Opacity.strongFill)
                        : Color.primary.opacity(KikiDesignTokens.Opacity.subtleFill))
            )
            .contentShape(RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous))
            .opacity(plan.isAvailable && !isDisabled ? 1 : KikiDesignTokens.Opacity.disabledContent)
        }
        .buttonStyle(.plain)
        .disabled(!plan.isAvailable || isDisabled)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spokenLabel(plan: plan, priceSuffix: priceSuffix, showsUnavailable: showsUnavailablePill))
        .accessibilityValue(plan.billingDetail)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Everything the row draws except the detail line, which is the value.
    static func spokenLabel(plan: KikiPaywallPlan, priceSuffix: String?, showsUnavailable: Bool) -> String {
        [
            plan.title,
            plan.badge,
            showsUnavailable && !plan.isAvailable ? "Unavailable" : nil,
            plan.displayPrice + (priceSuffix.map { " \($0)" } ?? ""),
            plan.originalPrice
        ]
        .compactMap { $0 }
        .joined(separator: ", ")
    }

    private var ringRow: some View {
        Button(action: onSelect) {
            HStack(alignment: .center, spacing: KikiDesignTokens.Spacing.l) {
                VStack(alignment: .leading, spacing: KikiDesignTokens.Spacing.xxs) {
                    HStack(spacing: KikiDesignTokens.Spacing.s) {
                        Text(plan.title)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.primary)

                        if let badge = plan.badge {
                            KikiPaywallPill(text: badge, tone: .accent, tint: tint)
                        }

                        if showsUnavailablePill, !plan.isAvailable {
                            KikiPaywallPill(text: "Unavailable", tone: .neutral, tint: tint)
                        }
                    }

                    if plan.billingDetail.isEmpty == false {
                        Text(plan.billingDetail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: KikiDesignTokens.Spacing.xs) {
                    if let originalPrice = plan.originalPrice {
                        Text(originalPrice)
                            .font(.callout)
                            .strikethrough()
                            .foregroundStyle(.secondary)
                    }

                    Text(plan.displayPrice)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if let priceSuffix {
                        Text(priceSuffix)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, KikiDesignTokens.Spacing.xl)
            .padding(.vertical, KikiDesignTokens.Spacing.l)
            .frame(maxWidth: .infinity)
            .contentShape(RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous)
                    .strokeBorder(
                        isSelected ? tint : Color(nsColor: .separatorColor),
                        lineWidth: isSelected ? 2 : 0.5
                    )
            )
            .opacity(plan.isAvailable ? 1 : KikiDesignTokens.Opacity.disabledContent)
        }
        .buttonStyle(.plain)
        .disabled(!plan.isAvailable || isDisabled)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(plan.title), \(plan.displayPrice)")
        .accessibilityValue(plan.billingDetail)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var radioRow: some View {
        Button(action: onSelect) {
            HStack(spacing: KikiDesignTokens.Spacing.l) {
                selectionIndicator

                HStack(spacing: KikiDesignTokens.Spacing.s) {
                    Text(plan.title)
                        .font(.callout.weight(.medium))

                    if let badge = plan.badge {
                        KikiPaywallPill(text: badge, tone: .accent, tint: tint)
                    }

                    if showsUnavailablePill, !plan.isAvailable {
                        KikiPaywallPill(text: "Unavailable", tone: .neutral, tint: tint)
                    }
                }

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: KikiDesignTokens.Spacing.xs) {
                    if let originalPrice = plan.originalPrice {
                        Text(originalPrice)
                            .font(.callout)
                            .strikethrough()
                            .foregroundStyle(.secondary)
                    }

                    Text(plan.displayPrice)
                        .font(.headline)
                        .foregroundStyle(isSelected ? tint : .primary)

                    if let priceSuffix {
                        Text(priceSuffix)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, KikiDesignTokens.Spacing.l)
            .padding(.vertical, KikiDesignTokens.Spacing.l)
            .background(
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous)
                    .fill(isSelected ? tint.opacity(KikiDesignTokens.Opacity.subtleFill) : Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.card, style: .continuous)
                    .strokeBorder(
                        isSelected ? tint.opacity(KikiDesignTokens.Opacity.selectedStrokeOpacity) : Color(nsColor: .separatorColor).opacity(KikiDesignTokens.Separator.mutedOpacity),
                        lineWidth: isSelected ? 1.25 : 0.75
                    )
            )
            .opacity(plan.isAvailable ? 1 : KikiDesignTokens.Opacity.disabledContent)
        }
        .buttonStyle(.plain)
        .disabled(!plan.isAvailable || isDisabled)
    }

    private var selectionIndicator: some View {
        ZStack {
            Circle()
                .stroke(
                    isSelected ? tint : Color(nsColor: .separatorColor),
                    lineWidth: 1.5
                )
                .frame(width: 18, height: 18)

            if isSelected {
                Circle()
                    .fill(tint)
                    .frame(width: 8, height: 8)
            }
        }
    }
}

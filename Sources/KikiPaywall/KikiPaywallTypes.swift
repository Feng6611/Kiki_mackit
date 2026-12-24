import AppKit
import CryptoKit
import SwiftUI

public enum KikiPaywallDefaults {
    public static let sheetWidth: CGFloat = 500
    public static let sheetHeight: CGFloat = 520
    public static let onboardingSheetWidth: CGFloat = 520
    public static let onboardingSheetHeight: CGFloat = 520
    public static let windowWidth: CGFloat = 520
    public static let windowHeight: CGFloat = 620
    public static let sheetPadding: CGFloat = 28
    static let shellBottomInset: CGFloat = 14

    /// Floor for a sheet that measures itself. Below this a sheet with only a
    /// header and one button stops reading as a sheet.
    public static let minimumSheetHeight: CGFloat = 380

    /// Ceiling for a compact sheet. Past this the content scrolls rather than
    /// growing a settings sheet taller than a small display's free space.
    public static let maximumSheetHeight: CGFloat = 720

    @available(*, deprecated, message: "Sheets measure their content; slack constants are no longer used.")
    public static let baseContentSlack: CGFloat = 56

    @available(*, deprecated, message: "Sheets measure their content; row-height constants are no longer used.")
    public static let minimumActionsGap: CGFloat = 20

    @available(*, deprecated, message: "Sheets measure their content; row-height constants are no longer used.")
    public static let statsRowHeight: CGFloat = 76

    @available(*, deprecated, message: "Sheets measure their content; row-height constants are no longer used.")
    public static let planRowHeight: CGFloat = 112

    @available(*, deprecated, message: "Sheets measure their content; row-height constants are no longer used.")
    public static let secondaryActionRowHeight: CGFloat = 44
}

public enum KikiPaywallSheetSize: Sendable {
    case compact
    case onboarding

    public var width: CGFloat {
        switch self {
        case .compact: return KikiPaywallDefaults.sheetWidth
        case .onboarding: return KikiPaywallDefaults.onboardingSheetWidth
        }
    }

    /// The height a sheet opens at, before its content reports its own.
    public var height: CGFloat {
        switch self {
        case .compact: return KikiPaywallDefaults.sheetHeight
        case .onboarding: return KikiPaywallDefaults.onboardingSheetHeight
        }
    }

    public var minimumHeight: CGFloat {
        KikiPaywallDefaults.minimumSheetHeight
    }

    /// How tall the sheet may grow before its content scrolls.
    ///
    /// An onboarding paywall is hosted inside the welcome window and cannot
    /// exceed it, so it is capped at its own height. A settings sheet has the
    /// screen to itself and may grow.
    public var maximumHeight: CGFloat {
        switch self {
        case .compact: return KikiPaywallDefaults.maximumSheetHeight
        case .onboarding: return KikiPaywallDefaults.onboardingSheetHeight
        }
    }
}

public struct KikiPaywallPlan: Equatable, Identifiable {
    public let id: String
    public let title: String
    public let displayPrice: String
    public let originalPrice: String?
    public let billingDetail: String
    public let badge: String?
    public let isAvailable: Bool

    public init(
        id: String,
        title: String,
        displayPrice: String,
        originalPrice: String? = nil,
        billingDetail: String,
        badge: String? = nil,
        isAvailable: Bool = true
    ) {
        self.id = id
        self.title = title
        self.displayPrice = displayPrice
        self.originalPrice = originalPrice
        self.billingDetail = billingDetail
        self.badge = badge
        self.isAvailable = isAvailable
    }
}

/// How a paywall arranges its plans.
///
/// - `cards`: side-by-side cards (the default).
/// - `rows`: full-width rows stacked vertically, each with title, detail line,
///   price and badge. The selected row carries a ring in the sheet's tint; no
///   radio circle is drawn.
/// - `prominentRows`: full-width rows filled with the sheet's tint, with larger
///   title and price and no border, above a taller primary button. Meant for a
///   paywall with one plan, where there is no choice to mark.
public enum KikiPaywallPlanLayout: Sendable {
    case cards
    case rows
    case prominentRows
}

/// Host-supplied layout options for a paywall surface. The default value is
/// the standard paywall: icon header, padded content, plan cards, the preset
/// sheet width.
public struct KikiPaywallLayout {
    /// A view that replaces the icon, title and subtitle header. It is drawn
    /// full-bleed, flush with the sheet's top and side edges, and decides its
    /// own height. The close button stays on top of it.
    public var hero: AnyView?

    /// How plans are arranged.
    public var planLayout: KikiPaywallPlanLayout

    /// The sheet width. `nil` uses the sheet size's width.
    public var width: CGFloat?

    /// A view that replaces everything above the actions: header or hero,
    /// stats, features and plans. It is drawn full-bleed, so the host owns its
    /// padding. Use it for an owner summary or a purchase success view.
    public var replacementContent: AnyView?

    /// A small headline above the features list. `nil` shows none; it is also
    /// not shown when there are no features.
    public var featuresHeading: String?

    public init(
        hero: AnyView? = nil,
        planLayout: KikiPaywallPlanLayout = .cards,
        width: CGFloat? = nil,
        replacementContent: AnyView? = nil,
        featuresHeading: String? = nil
    ) {
        self.hero = hero
        self.planLayout = planLayout
        self.width = width
        self.replacementContent = replacementContent
        self.featuresHeading = featuresHeading
    }

    /// The standard paywall.
    public static var standard: KikiPaywallLayout { KikiPaywallLayout() }
}

public struct KikiPaywallHeaderConfig {
    public let title: String
    public let subtitle: String
    public let icon: NSImage?

    public init(
        title: String,
        subtitle: String,
        icon: NSImage? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
    }
}

/// Two configs with the same `value` and `label` derive the same `id` and
/// are treated as one element by `ForEach`. Pass an explicit `id` when the
/// same stat must appear more than once.
public struct KikiPaywallStatConfig: Identifiable, Equatable {
    public let id: String
    public let value: String
    public let label: String

    public init(id: String? = nil, value: String, label: String) {
        self.id = id ?? "\(value)\u{1F}\(label)"
        self.value = value
        self.label = label
    }
}

/// Visual weight for a paywall action.
///
/// - `bordered`: full-width bordered button rendered in the actions area
///   under the primary CTA (current default).
/// - `footerLink`: subtle text-only link rendered in a dot-separated row
///   inside the footer slot. Use for restore, retry, or "manage subscription"
///   style actions that should not compete with the primary purchase CTA.
public enum KikiPaywallActionStyle: Sendable {
    case bordered
    case footerLink
}

/// The implicit ID is stable for the same title and style. Supply explicit
/// IDs for distinct actions that share both values.
public struct KikiPaywallActionConfig: Identifiable {
    public let id: UUID
    public let title: String
    public let isLoading: Bool
    public let isEnabled: Bool
    public let style: KikiPaywallActionStyle
    public let action: @MainActor () -> Void

    public init(
        title: String,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        style: KikiPaywallActionStyle = .bordered,
        action: @escaping @MainActor () -> Void
    ) {
        self.init(
            id: Self.defaultID(title: title, style: style),
            title: title,
            isLoading: isLoading,
            isEnabled: isEnabled,
            style: style,
            action: action
        )
    }

    public init(
        id: UUID,
        title: String,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        style: KikiPaywallActionStyle = .bordered,
        action: @escaping @MainActor () -> Void
    ) {
        self.id = id
        self.title = title
        self.isLoading = isLoading
        self.isEnabled = isEnabled
        self.style = style
        self.action = action
    }

    private static func defaultID(title: String, style: KikiPaywallActionStyle) -> UUID {
        let styleKey: String
        switch style {
        case .bordered: styleKey = "bordered"
        case .footerLink: styleKey = "footerLink"
        }

        let name = "KikiPaywallAction.\(styleKey).\(title.precomposedStringWithCanonicalMapping)"
        var bytes = Array(SHA256.hash(data: Data(name.utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x80 // Version 8, application-defined.
        bytes[8] = (bytes[8] & 0x3F) | 0x80 // RFC UUID variant.
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}

import AppKit
import KikiCore
import KikiAuthorization
import KikiDesign
import SwiftUI

public struct KikiOnboardingPermissionRow: View {
    private let panel: KikiAuthorizationPanel
    private let instruction: String
    private let trustNote: String?
    private let authorizedLabel: String
    private let unauthorizedLabel: String
    private let tint: Color
    @State private var refreshID = UUID()

    @usableFromInline
    static var defaultAuthorizedLabel: String {
        KikiLocalization.string("Allowed", module: .module)
    }

    @usableFromInline
    static var defaultUnauthorizedLabel: String {
        KikiLocalization.string("Not connected", module: .module)
    }

    public init(
        panel: KikiAuthorizationPanel,
        instruction: String,
        trustNote: String? = nil,
        authorizedLabel: String = defaultAuthorizedLabel,
        unauthorizedLabel: String = defaultUnauthorizedLabel,
        tint: Color = .accentColor
    ) {
        self.panel = panel
        self.instruction = instruction
        self.trustNote = trustNote
        self.authorizedLabel = authorizedLabel
        self.unauthorizedLabel = unauthorizedLabel
        self.tint = tint
    }

    public var body: some View {
        Button {
            KikiAuthorizationAssistant.shared.present(
                panel: panel,
                instruction: instruction
            )
        } label: {
            HStack(alignment: .top, spacing: KikiDesignTokens.Spacing.l) {
                Image(systemName: panel.systemImage)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(tint)
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: KikiDesignTokens.Spacing.xs) {
                    HStack(spacing: KikiDesignTokens.Spacing.m) {
                        Text(panel.title)
                            .font(.headline)

                        statusPill
                    }

                    Text(instruction)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let trustNote {
                        Text(trustNote)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, KikiDesignTokens.Spacing.xxs)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(KikiDesignTokens.Spacing.xl)
            .background {
                RoundedRectangle(cornerRadius: KikiDesignTokens.CornerRadius.panel, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            }
        }
        .buttonStyle(.plain)
        .id(refreshID)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshID = UUID()
        }
    }

    /// Only the authorized state gets a colored pill; unauthorized reads as
    /// a subtle neutral status. Permission absence is common at first launch
    /// and doesn't warrant a warning-tone treatment that pulls the eye away
    /// from the primary Onboarding action.
    @ViewBuilder
    private var statusPill: some View {
        if panel.isAuthorized {
            Text(authorizedLabel)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(nsColor: .systemGreen))
                .padding(.horizontal, KikiDesignTokens.Spacing.m)
                .padding(.vertical, KikiDesignTokens.Spacing.xxs)
                .background(
                    Capsule()
                        .fill(Color(nsColor: .systemGreen).opacity(KikiDesignTokens.Opacity.badgeFill))
                )
        } else {
            Text(unauthorizedLabel)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, KikiDesignTokens.Spacing.m)
                .padding(.vertical, KikiDesignTokens.Spacing.xxs)
                .background(
                    Capsule()
                        .fill(Color(nsColor: .quaternaryLabelColor))
                )
        }
    }
}

import AppKit
import KikiDesign
import SwiftUI

public enum KikiScreenEdgeOverlayBehavior: Equatable {
    case persistent
    case momentary(duration: TimeInterval)
}

public enum KikiScreenEdgeOverlayMotion: Equatable {
    case breathing
    case breathingWithEntryBurst
    case blink
    case steady
}

public struct KikiScreenEdgeOverlayStyle {
    public static let defaultBreathingDuration: TimeInterval = 3.2
    public static let defaultGlowIntensity = 0.85
    static let toastHorizontalPadding: CGFloat = 13
    static let toastVerticalPadding: CGFloat = 10
    /// The toast icon keeps its tuned 9 pt radius rather than the 10 pt card token.
    static let toastIconRadius: CGFloat = 9
    /// Edge-glow blend: the effect's own tuning, not chrome opacity levels.
    static let glowEdgeCore = 0.52
    static let glowEdgeEnd = 0.50
    static let glowCompanion = 0.18
    static let glowCornerCore = 0.46
    static let glowCornerCompanion = 0.15
    static let glowShadow = 0.54

    public private(set) var edgeLineWidth: CGFloat
    public private(set) var glowDepth: CGFloat
    public private(set) var sideGlowDepth: CGFloat
    public private(set) var washOpacity: Double
    public private(set) var cornerLengthRatio: CGFloat
    public private(set) var maxCornerLength: CGFloat
    public private(set) var cornerThickness: CGFloat
    public private(set) var cornerShadowRadius: CGFloat
    public private(set) var toastWidth: CGFloat
    public private(set) var toastTopPadding: CGFloat
    public private(set) var toastCornerRadius: CGFloat
    public private(set) var toastIconCornerRadius: CGFloat
    public private(set) var fadeInDuration: TimeInterval
    public private(set) var fadeOutDuration: TimeInterval
    public private(set) var toastFadeOutDuration: TimeInterval
    public private(set) var entryBurstDuration: TimeInterval
    public private(set) var entryBurstOpacityBoost: Double
    public private(set) var entryBurstLineWidthBoost: CGFloat
    public private(set) var breathingGlowScale: CGFloat
    public private(set) var breathingLineWidthBoost: CGFloat
    public private(set) var breathingDuration: TimeInterval
    public private(set) var breathingMinOpacity: Double
    public private(set) var breathingMaxOpacity: Double
    public private(set) var blinkDuration: TimeInterval
    public private(set) var panelLevel: NSWindow.Level

    init(
        edgeLineWidth: CGFloat = 3,
        glowDepth: CGFloat = 62,
        sideGlowDepth: CGFloat = 58,
        washOpacity: Double = 0.034,
        cornerLengthRatio: CGFloat = 0.085,
        maxCornerLength: CGFloat = 120,
        cornerThickness: CGFloat = 5,
        cornerShadowRadius: CGFloat = 16,
        toastWidth: CGFloat = 340,
        toastTopPadding: CGFloat = 60,
        toastCornerRadius: CGFloat = KikiDesignTokens.CornerRadius.iconLarge,
        toastIconCornerRadius: CGFloat = KikiScreenEdgeOverlayStyle.toastIconRadius,
        fadeInDuration: TimeInterval = 0.2,
        fadeOutDuration: TimeInterval = 0.42,
        toastFadeOutDuration: TimeInterval = 0.35,
        entryBurstDuration: TimeInterval = 0.52,
        entryBurstOpacityBoost: Double = 0.22,
        entryBurstLineWidthBoost: CGFloat = 1.5,
        breathingGlowScale: CGFloat = 0.16,
        breathingLineWidthBoost: CGFloat = 0.45,
        breathingDuration: TimeInterval = 3.2,
        breathingMinOpacity: Double = 0.5,
        breathingMaxOpacity: Double = 0.82,
        blinkDuration: TimeInterval = 0.28,
        panelLevel: NSWindow.Level = .screenSaver
    ) {
        self.edgeLineWidth = edgeLineWidth
        self.glowDepth = glowDepth
        self.sideGlowDepth = sideGlowDepth
        self.washOpacity = washOpacity
        self.cornerLengthRatio = cornerLengthRatio
        self.maxCornerLength = maxCornerLength
        self.cornerThickness = cornerThickness
        self.cornerShadowRadius = cornerShadowRadius
        self.toastWidth = toastWidth
        self.toastTopPadding = toastTopPadding
        self.toastCornerRadius = toastCornerRadius
        self.toastIconCornerRadius = toastIconCornerRadius
        self.fadeInDuration = fadeInDuration
        self.fadeOutDuration = fadeOutDuration
        self.toastFadeOutDuration = toastFadeOutDuration
        self.entryBurstDuration = entryBurstDuration
        self.entryBurstOpacityBoost = entryBurstOpacityBoost
        self.entryBurstLineWidthBoost = entryBurstLineWidthBoost
        self.breathingGlowScale = breathingGlowScale
        self.breathingLineWidthBoost = breathingLineWidthBoost
        self.breathingDuration = breathingDuration
        self.breathingMinOpacity = breathingMinOpacity
        self.breathingMaxOpacity = breathingMaxOpacity
        self.blinkDuration = blinkDuration
        self.panelLevel = panelLevel
    }

    public init(
        glowIntensity: Double = Self.defaultGlowIntensity,
        toastWidth: CGFloat = 340,
        panelLevel: NSWindow.Level = .screenSaver,
        toastDuration: TimeInterval = 5
    ) {
        let intensity = min(max(glowIntensity, 0), 1)
        self.init(
            edgeLineWidth: 2.5 + 0.75 * CGFloat(intensity),
            glowDepth: 88 * CGFloat(intensity),
            sideGlowDepth: 82 * CGFloat(intensity),
            washOpacity: 0.044 * intensity,
            cornerThickness: 6.8 * CGFloat(intensity),
            cornerShadowRadius: 21 * CGFloat(intensity),
            toastWidth: toastWidth,
            toastFadeOutDuration: min(max(toastDuration * 0.07, 0.25), 0.45),
            entryBurstOpacityBoost: 0.1 + 0.2 * intensity,
            entryBurstLineWidthBoost: 0.7 + 1.5 * CGFloat(intensity),
            breathingGlowScale: 0.14 + 0.16 * CGFloat(intensity),
            breathingLineWidthBoost: 0.22 + 0.34 * CGFloat(intensity),
            breathingDuration: Self.defaultBreathingDuration,
            breathingMinOpacity: 0.48 + 0.08 * intensity,
            breathingMaxOpacity: 0.7 + 0.16 * intensity,
            panelLevel: panelLevel
        )
    }

    public static let `default` = KikiScreenEdgeOverlayStyle(
        edgeLineWidth: 3,
        glowDepth: 62,
        sideGlowDepth: 58,
        washOpacity: 0.034,
        cornerLengthRatio: 0.085,
        maxCornerLength: 120,
        cornerThickness: 5,
        cornerShadowRadius: 16,
        toastWidth: 340,
        toastTopPadding: 60,
        toastCornerRadius: KikiDesignTokens.CornerRadius.iconLarge,
        toastIconCornerRadius: KikiScreenEdgeOverlayStyle.toastIconRadius,
        fadeInDuration: 0.2,
        fadeOutDuration: 0.42,
        toastFadeOutDuration: 0.35,
        entryBurstDuration: 0.52,
        entryBurstOpacityBoost: 0.22,
        entryBurstLineWidthBoost: 1.5,
        breathingGlowScale: 0.16,
        breathingLineWidthBoost: 0.45,
        breathingDuration: defaultBreathingDuration,
        breathingMinOpacity: 0.5,
        breathingMaxOpacity: 0.82,
        blinkDuration: 0.28,
        panelLevel: .screenSaver
    )

    public static func screenEdge(
        glowIntensity: Double = 0.85,
        panelLevel: NSWindow.Level = .screenSaver
    ) -> KikiScreenEdgeOverlayStyle {
        let intensity = min(max(glowIntensity, 0), 1)

        return KikiScreenEdgeOverlayStyle(
            edgeLineWidth: 2.5 + 0.75 * CGFloat(intensity),
            glowDepth: 88 * CGFloat(intensity),
            sideGlowDepth: 82 * CGFloat(intensity),
            washOpacity: 0.044 * intensity,
            cornerThickness: 6.8 * CGFloat(intensity),
            cornerShadowRadius: 21 * CGFloat(intensity),
            entryBurstOpacityBoost: 0.1 + 0.2 * intensity,
            entryBurstLineWidthBoost: 0.7 + 1.5 * CGFloat(intensity),
            breathingGlowScale: 0.14 + 0.16 * CGFloat(intensity),
            breathingLineWidthBoost: 0.22 + 0.34 * CGFloat(intensity),
            breathingDuration: Self.defaultBreathingDuration,
            breathingMinOpacity: 0.48 + 0.08 * intensity,
            breathingMaxOpacity: 0.7 + 0.16 * intensity,
            panelLevel: panelLevel
        )
    }
}

public enum KikiOverlayTone {
    case alert
    case success
    case warning
}

public struct KikiScreenEdgeOverlayPresentation {
    public var title: String
    public var subtitle: String
    public var systemImage: String
    public var tint: Color
    public var companionTint: Color
    public var behavior: KikiScreenEdgeOverlayBehavior
    public var motion: KikiScreenEdgeOverlayMotion
    public var toastDuration: TimeInterval
    public var edgeDuration: TimeInterval?

    public init(
        title: String,
        subtitle: String,
        systemImage: String,
        tint: Color,
        companionTint: Color,
        behavior: KikiScreenEdgeOverlayBehavior,
        motion: KikiScreenEdgeOverlayMotion,
        toastDuration: TimeInterval = 5,
        edgeDuration: TimeInterval? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.tint = tint
        self.companionTint = companionTint
        self.behavior = behavior
        self.motion = motion
        self.toastDuration = toastDuration
        self.edgeDuration = edgeDuration
    }

    public static func lockStarted(
        tone: KikiOverlayTone = .alert,
        title: String = "Locked",
        subtitle: String = "",
        systemImage: String = "lock.fill",
        tint: Color? = nil,
        companionTint: Color? = nil,
        motion: KikiScreenEdgeOverlayMotion = .breathingWithEntryBurst,
        toastDuration: TimeInterval = 5
    ) -> KikiScreenEdgeOverlayPresentation {
        let palette = startPalette(for: tone)
        return KikiScreenEdgeOverlayPresentation(
            title: title,
            subtitle: subtitle,
            systemImage: systemImage,
            tint: tint ?? palette.tint,
            companionTint: companionTint ?? palette.companionTint,
            behavior: .persistent,
            motion: motion,
            toastDuration: toastDuration,
            edgeDuration: nil
        )
    }

    public static func lockEnded(
        tone: KikiOverlayTone = .alert,
        title: String = "Unlocked",
        subtitle: String = "",
        systemImage: String = "checkmark",
        tint: Color? = nil,
        companionTint: Color? = nil,
        motion: KikiScreenEdgeOverlayMotion = .breathingWithEntryBurst,
        toastDuration: TimeInterval = 5,
        edgeDuration: TimeInterval = 1.5
    ) -> KikiScreenEdgeOverlayPresentation {
        let palette = endedPalette(for: tone)
        return KikiScreenEdgeOverlayPresentation(
            title: title,
            subtitle: subtitle,
            systemImage: systemImage,
            tint: tint ?? palette.tint,
            companionTint: companionTint ?? palette.companionTint,
            behavior: .momentary(duration: toastDuration + 0.35),
            motion: motion,
            toastDuration: toastDuration,
            edgeDuration: edgeDuration
        )
    }

    public static func warning(
        tone: KikiOverlayTone = .warning,
        title: String = "Warning",
        subtitle: String = "",
        systemImage: String = "exclamationmark.triangle.fill",
        tint: Color? = nil,
        companionTint: Color? = nil,
        motion: KikiScreenEdgeOverlayMotion = .blink,
        toastDuration: TimeInterval = 5,
        edgeDuration: TimeInterval = 1.8
    ) -> KikiScreenEdgeOverlayPresentation {
        let palette = warningPalette(for: tone)
        return KikiScreenEdgeOverlayPresentation(
            title: title,
            subtitle: subtitle,
            systemImage: systemImage,
            tint: tint ?? palette.tint,
            companionTint: companionTint ?? palette.companionTint,
            behavior: .momentary(duration: toastDuration + 0.35),
            motion: motion,
            toastDuration: toastDuration,
            edgeDuration: edgeDuration
        )
    }

    private static func startPalette(for tone: KikiOverlayTone) -> (tint: Color, companionTint: Color) {
        switch tone {
        case .alert:
            return (KikiOverlayPaletteValues.orange, KikiOverlayPaletteValues.deepOrange)
        case .success:
            return (KikiOverlayPaletteValues.success, KikiOverlayPaletteValues.deepSuccess)
        case .warning:
            return (KikiOverlayPaletteValues.warning, KikiOverlayPaletteValues.orange)
        }
    }

    private static func endedPalette(for tone: KikiOverlayTone) -> (tint: Color, companionTint: Color) {
        switch tone {
        case .alert:
            return (KikiOverlayPaletteValues.brightOrange, KikiOverlayPaletteValues.deepOrange)
        case .success:
            return (KikiOverlayPaletteValues.success, KikiOverlayPaletteValues.deepSuccess)
        case .warning:
            return (KikiOverlayPaletteValues.warning, KikiOverlayPaletteValues.orange)
        }
    }

    private static func warningPalette(for tone: KikiOverlayTone) -> (tint: Color, companionTint: Color) {
        switch tone {
        case .alert:
            return (KikiOverlayPaletteValues.orange, KikiOverlayPaletteValues.deepOrange)
        case .success:
            return (KikiOverlayPaletteValues.success, KikiOverlayPaletteValues.deepSuccess)
        case .warning:
            return (KikiOverlayPaletteValues.warning, KikiOverlayPaletteValues.orange)
        }
    }
}

private enum KikiOverlayPaletteValues {
    static let orange = Color(nsColor: .systemOrange)
    static let brightOrange = Color(nsColor: .systemYellow)
    static let deepOrange = Color(nsColor: .systemRed)
    static let success = Color(nsColor: .systemGreen)
    static let deepSuccess = Color(nsColor: .systemTeal)
    static let warning = Color(nsColor: .systemOrange)
}

@available(*, deprecated, message: "Use KikiOverlayTone or explicit tint parameters instead.")
public enum KikiScreenEdgeOverlayPalette {
    public static let orange = KikiOverlayPaletteValues.orange
    public static let brightOrange = KikiOverlayPaletteValues.brightOrange
    public static let deepOrange = KikiOverlayPaletteValues.deepOrange
    public static let success = KikiOverlayPaletteValues.success
    public static let deepSuccess = KikiOverlayPaletteValues.deepSuccess
    public static let warning = KikiOverlayPaletteValues.warning
}

@MainActor
public final class KikiScreenEdgeOverlayController {
    private var style: KikiScreenEdgeOverlayStyle
    private var panels: [NSPanel] = []
    private var hideWorkItem: DispatchWorkItem?
    private var screenObserver: NSObjectProtocol?
    private var currentPresentation: KikiScreenEdgeOverlayPresentation?
    private var presentationID = 0

    public private(set) var isPresenting = false

    public init(style: KikiScreenEdgeOverlayStyle = .default) {
        self.style = style
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshForCurrentMode()
            }
        }
    }

    deinit {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    public func show(_ presentation: KikiScreenEdgeOverlayPresentation) {
        presentationID += 1
        let currentPresentationID = presentationID
        currentPresentation = presentation
        isPresenting = true
        hideWorkItem?.cancel()

        rebuildPanels(presentation: presentation)
        panels.forEach { panel in
            panel.alphaValue = 0
            panel.orderFrontRegardless()
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = style.fadeInDuration
            panels.forEach { $0.animator().alphaValue = 1 }
        }

        guard case .momentary(let duration) = presentation.behavior else {
            return
        }

        let workItem = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.fadeOut(presentationID: currentPresentationID)
            }
        }
        hideWorkItem = workItem
        DispatchQueue.main.asyncAfter(
            deadline: .now() + duration,
            execute: workItem
        )
    }

    public func updateStyle(_ style: KikiScreenEdgeOverlayStyle) {
        self.style = style
        panels.forEach { $0.level = style.panelLevel }
        refreshForCurrentMode()
    }

    public func hideImmediately() {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        currentPresentation = nil
        isPresenting = false
        panels.forEach {
            $0.orderOut(nil)
            $0.contentView = nil
        }
    }

    private func rebuildPanels(presentation: KikiScreenEdgeOverlayPresentation) {
        let existingPanels = panels
        panels = NSScreen.screens.enumerated().map { index, screen in
            let panel = index < existingPanels.count ? existingPanels[index] : makePanel()
            configure(panel: panel, screen: screen, presentation: presentation)
            return panel
        }

        if existingPanels.count > panels.count {
            existingPanels.dropFirst(panels.count).forEach { $0.orderOut(nil) }
        }
    }

    private func configure(panel: NSPanel, screen: NSScreen, presentation: KikiScreenEdgeOverlayPresentation) {
        panel.setFrame(screen.frame, display: true)
        panel.contentView = NSHostingView(
            rootView: KikiScreenEdgeOverlayView(
                presentation: presentation,
                style: style
            )
        )
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isMovable = false
        panel.isOpaque = false
        panel.isReleasedWhenClosed = false
        panel.level = style.panelLevel
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .ignoresCycle,
            .stationary,
            .transient
        ]
        return panel
    }

    private func fadeOut(presentationID: Int) {
        guard presentationID == self.presentationID else {
            return
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = style.fadeOutDuration
            panels.forEach { $0.animator().alphaValue = 0 }
        } completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, presentationID == self.presentationID else {
                    return
                }
                self.currentPresentation = nil
                self.isPresenting = false
                self.panels.forEach {
                    $0.orderOut(nil)
                    $0.contentView = nil
                }
            }
        }
    }

    private func refreshForCurrentMode() {
        guard let currentPresentation else {
            return
        }
        rebuildPanels(presentation: currentPresentation)
        panels.forEach {
            $0.alphaValue = 1
            $0.orderFrontRegardless()
        }
    }
}

private struct KikiScreenEdgeOverlayView: View {
    let presentation: KikiScreenEdgeOverlayPresentation
    let style: KikiScreenEdgeOverlayStyle

    @State private var appearedAt = Date()
    @State private var edgeVisible = false
    @State private var traceProgress: CGFloat = 0
    @State private var toastVisible = false
    @State private var entryBurst = false

    private func activeOpacity(breathAmount: Double) -> Double {
        guard edgeVisible else {
            return 0
        }

        let baseOpacity: Double
        switch presentation.motion {
        case .steady:
            baseOpacity = style.breathingMaxOpacity
        case .breathing, .breathingWithEntryBurst:
            baseOpacity = style.breathingMinOpacity
                + (style.breathingMaxOpacity - style.breathingMinOpacity) * breathAmount
        case .blink:
            baseOpacity = 0.3 + 0.7 * breathAmount
        }

        guard entryBurst else {
            return baseOpacity
        }
        return min(1, baseOpacity + style.entryBurstOpacityBoost)
    }

    private func activeLineWidth(breathAmount: Double) -> CGFloat {
        style.edgeLineWidth
            + activeBreathingLineWidthBoost(breathAmount: breathAmount)
            + (entryBurst ? style.entryBurstLineWidthBoost : 0)
    }

    private func activeBreathingLineWidthBoost(breathAmount: Double) -> CGFloat {
        switch presentation.motion {
        case .breathing, .breathingWithEntryBurst:
            return style.breathingLineWidthBoost * CGFloat(breathAmount)
        case .blink:
            return style.breathingLineWidthBoost * CGFloat(0.25 + 0.75 * breathAmount)
        case .steady:
            return 0
        }
    }

    private func activeGlowScale(breathAmount: Double) -> CGFloat {
        guard edgeVisible else {
            return 0
        }

        let baseScale: CGFloat
        switch presentation.motion {
        case .breathing, .breathingWithEntryBurst:
            baseScale = 1 + style.breathingGlowScale * CGFloat(breathAmount)
        case .blink:
            baseScale = 0.96 + 0.16 * CGFloat(breathAmount)
        case .steady:
            baseScale = 1
        }

        return entryBurst ? baseScale + style.breathingGlowScale * 0.65 : baseScale
    }

    private func motionAmount(at date: Date) -> Double {
        switch presentation.motion {
        case .steady:
            return 1
        case .breathing, .breathingWithEntryBurst:
            return oscillationAmount(
                at: date,
                cycleDuration: max(1.8, style.breathingDuration),
                startsLow: true
            )
        case .blink:
            return oscillationAmount(
                at: date,
                cycleDuration: max(0.16, style.blinkDuration * 2),
                startsLow: false
            )
        }
    }

    private func oscillationAmount(
        at date: Date,
        cycleDuration: TimeInterval,
        startsLow: Bool
    ) -> Double {
        let elapsed = max(0, date.timeIntervalSince(appearedAt))
        let progress = elapsed.truncatingRemainder(dividingBy: cycleDuration) / cycleDuration
        let phaseOffset = startsLow ? -Double.pi / 2 : 0
        let raw = (sin(progress * 2 * Double.pi + phaseOffset) + 1) / 2
        return min(max(raw, 0), 1)
    }

    @ViewBuilder
    private func edgeChrome(at date: Date) -> some View {
        let breathAmount = motionAmount(at: date)
        let opacity = activeOpacity(breathAmount: breathAmount)

        KikiScreenEdgeGlowLayer(
            color: presentation.tint,
            companionColor: presentation.companionTint,
            opacity: opacity,
            glowScale: activeGlowScale(breathAmount: breathAmount),
            style: style
        )

        KikiScreenBorderShape()
            .trim(from: 0, to: traceProgress)
            .stroke(
                presentation.tint.opacity(opacity),
                style: StrokeStyle(
                    lineWidth: activeLineWidth(breathAmount: breathAmount),
                    lineCap: .round,
                    lineJoin: .round
                )
            )
            .padding(KikiDesignTokens.Spacing.xxs)

        KikiCornerAccentLayer(
            color: presentation.tint,
            opacity: opacity,
            style: style
        )
    }

    var body: some View {
        ZStack(alignment: .top) {
            if presentation.motion != .steady && edgeVisible {
                TimelineView(.periodic(from: appearedAt, by: 1.0 / 30.0)) { timeline in
                    ZStack {
                        edgeChrome(at: timeline.date)
                    }
                }
            } else {
                edgeChrome(at: appearedAt)
            }

            KikiEdgeFeedbackToast(
                title: presentation.title,
                subtitle: presentation.subtitle,
                systemImage: presentation.systemImage,
                tint: presentation.tint,
                style: style
            )
            .padding(.top, style.toastTopPadding)
            .opacity(toastVisible ? 1 : 0)
            .offset(y: toastVisible ? 0 : -10)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            appearedAt = Date()
            let shouldBurst = presentation.motion == .breathingWithEntryBurst
            entryBurst = shouldBurst

            withAnimation(.easeOut(duration: 0.42)) {
                edgeVisible = true
                traceProgress = 1
                toastVisible = true
            }

            if shouldBurst {
                DispatchQueue.main.asyncAfter(deadline: .now() + style.entryBurstDuration) {
                    withAnimation(.easeOut(duration: 0.36)) {
                        entryBurst = false
                    }
                }
            }

            if let edgeDuration = presentation.edgeDuration {
                DispatchQueue.main.asyncAfter(deadline: .now() + edgeDuration) {
                    withAnimation(.easeOut(duration: 0.34)) {
                        edgeVisible = false
                    }
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + presentation.toastDuration) {
                withAnimation(.easeInOut(duration: style.toastFadeOutDuration)) {
                    toastVisible = false
                }
            }
        }
    }
}

private struct KikiEdgeFeedbackToast: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    let style: KikiScreenEdgeOverlayStyle

    var body: some View {
        let toastShape = RoundedRectangle(cornerRadius: style.toastCornerRadius, style: .continuous)

        HStack(spacing: KikiDesignTokens.Spacing.l) {
            ZStack {
                RoundedRectangle(cornerRadius: style.toastIconCornerRadius, style: .continuous)
                    .fill(tint.opacity(KikiDesignTokens.Opacity.strongFill))
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(tint)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: KikiDesignTokens.Spacing.xxs) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, KikiScreenEdgeOverlayStyle.toastHorizontalPadding)
        .padding(.vertical, KikiScreenEdgeOverlayStyle.toastVerticalPadding)
        .frame(width: style.toastWidth)
        .kikiMaterialSurface(
            in: toastShape,
            material: .thinMaterial,
            tint: Color(nsColor: .controlBackgroundColor),
            tintOpacity: KikiDesignTokens.Opacity.badgeFill
        )
        .overlay {
            toastShape
                .strokeBorder(.primary.opacity(KikiDesignTokens.Opacity.mediumFill), lineWidth: 0.8)
        }
        .shadow(color: .black.opacity(KikiDesignTokens.Opacity.strongFill), radius: 16, x: 0, y: 8)
    }
}

private struct KikiScreenBorderShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct KikiScreenEdgeGlowLayer: View {
    let color: Color
    let companionColor: Color
    let opacity: Double
    let glowScale: CGFloat
    let style: KikiScreenEdgeOverlayStyle

    var body: some View {
        ZStack {
            Rectangle()
                .fill(color.opacity(opacity * style.washOpacity))

            VStack(spacing: 0) {
                glow(.top)
                Spacer(minLength: 0)
                glow(.bottom)
            }

            HStack(spacing: 0) {
                glow(.leading)
                Spacer(minLength: 0)
                glow(.trailing)
            }
        }
    }

    @ViewBuilder
    private func glow(_ edge: Edge) -> some View {
        switch edge {
        case .top:
            LinearGradient(
                colors: [
                    color.opacity(opacity * KikiScreenEdgeOverlayStyle.glowEdgeCore),
                    companionColor.opacity(opacity * KikiScreenEdgeOverlayStyle.glowCompanion),
                    .clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: style.glowDepth * glowScale)
        case .bottom:
            LinearGradient(
                colors: [
                    .clear,
                    companionColor.opacity(opacity * KikiScreenEdgeOverlayStyle.glowCompanion),
                    color.opacity(opacity * KikiScreenEdgeOverlayStyle.glowEdgeEnd)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: style.glowDepth * glowScale)
        case .leading:
            LinearGradient(
                colors: [
                    color.opacity(opacity * KikiScreenEdgeOverlayStyle.glowCornerCore),
                    companionColor.opacity(opacity * KikiScreenEdgeOverlayStyle.glowCornerCompanion),
                    .clear
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: style.sideGlowDepth * glowScale)
        case .trailing:
            LinearGradient(
                colors: [
                    .clear,
                    companionColor.opacity(opacity * KikiScreenEdgeOverlayStyle.glowCornerCompanion),
                    color.opacity(opacity * KikiScreenEdgeOverlayStyle.glowCornerCore)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: style.sideGlowDepth * glowScale)
        }
    }
}

private struct KikiCornerAccentLayer: View {
    let color: Color
    let opacity: Double
    let style: KikiScreenEdgeOverlayStyle

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let length = min(max(size.width, size.height) * style.cornerLengthRatio, style.maxCornerLength)

            ZStack {
                corner(length: length)
                    .position(x: length / 2, y: length / 2)

                corner(length: length)
                    .rotationEffect(.degrees(90))
                    .position(x: size.width - length / 2, y: length / 2)

                corner(length: length)
                    .rotationEffect(.degrees(180))
                    .position(x: size.width - length / 2, y: size.height - length / 2)

                corner(length: length)
                    .rotationEffect(.degrees(270))
                    .position(x: length / 2, y: size.height - length / 2)
            }
        }
    }

    private func corner(length: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(color.opacity(opacity))
                .frame(width: length, height: style.cornerThickness)
            Rectangle()
                .fill(color.opacity(opacity))
                .frame(width: style.cornerThickness, height: length)
        }
        .shadow(
            color: color.opacity(opacity * KikiScreenEdgeOverlayStyle.glowShadow),
            radius: style.cornerShadowRadius,
            x: 0,
            y: 0
        )
    }
}

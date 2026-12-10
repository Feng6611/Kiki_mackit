import Foundation
@testable import KikiOverlay
import Testing

struct KikiOverlayTests {
    @Test("Screen edge overlay presets expose expected metadata")
    func screenEdgeOverlayPresetsExposeExpectedMetadata() {
        let lockStarted = KikiScreenEdgeOverlayPresentation.lockStarted(
            tone: .alert,
            title: "Keyboard locked",
            subtitle: "Hold shortcut to unlock"
        )
        #expect(lockStarted.title == "Keyboard locked")
        #expect(lockStarted.systemImage == "lock.fill")
        #expect(lockStarted.behavior == .persistent)
        #expect(lockStarted.motion == .breathingWithEntryBurst)
        #expect(lockStarted.toastDuration == 5)
        #expect(lockStarted.edgeDuration == nil)

        let lockEnded = KikiScreenEdgeOverlayPresentation.lockEnded(
            tone: .success,
            title: "Keyboard unlocked"
        )
        #expect(lockEnded.title == "Keyboard unlocked")
        #expect(lockEnded.systemImage == "checkmark")
        #expect(lockEnded.behavior == .momentary(duration: 5.35))
        #expect(lockEnded.motion == .breathingWithEntryBurst)
        #expect(lockEnded.toastDuration == 5)
        #expect(lockEnded.edgeDuration == 1.5)

        let warning = KikiScreenEdgeOverlayPresentation.warning(
            tone: .warning,
            title: "Lock stopped"
        )
        #expect(warning.title == "Lock stopped")
        #expect(warning.systemImage == "exclamationmark.triangle.fill")
        #expect(warning.behavior == .momentary(duration: 5.35))
        #expect(warning.motion == .blink)
        #expect(warning.edgeDuration == 1.8)
    }

    @Test("Screen edge overlay default style exposes soft breathing values")
    func screenEdgeOverlayDefaultStyleExposesSoftBreathingValues() {
        let style = KikiScreenEdgeOverlayStyle.default

        #expect(style.edgeLineWidth == 3)
        #expect(style.glowDepth == 62)
        #expect(style.sideGlowDepth == 58)
        #expect(style.cornerThickness == 5)
        #expect(style.toastWidth == 340)
        #expect(style.breathingDuration == KikiScreenEdgeOverlayStyle.defaultBreathingDuration)
        #expect(style.breathingMinOpacity == 0.5)
        #expect(style.breathingMaxOpacity == 0.82)
        #expect(style.breathingGlowScale == 0.16)
        #expect(style.breathingLineWidthBoost == 0.45)
        #expect(style.entryBurstDuration == 0.52)
        #expect(style.entryBurstLineWidthBoost == 1.5)
    }

    @Test("Screen edge overlay style factory maps intensity as composite glow")
    func screenEdgeOverlayStyleFactoryMapsIntensityAsCompositeGlow() {
        let borderOnly = KikiScreenEdgeOverlayStyle.screenEdge(glowIntensity: 0)

        #expect(borderOnly.edgeLineWidth > 0)
        #expect(borderOnly.glowDepth == 0)
        #expect(borderOnly.sideGlowDepth == 0)
        #expect(borderOnly.washOpacity == 0)
        #expect(borderOnly.cornerThickness == 0)
        #expect(borderOnly.cornerShadowRadius == 0)
        #expect(borderOnly.entryBurstOpacityBoost > 0)
        #expect(borderOnly.entryBurstLineWidthBoost > 0)
        #expect(borderOnly.breathingGlowScale > 0)
        #expect(borderOnly.breathingLineWidthBoost > 0)
        #expect(borderOnly.breathingDuration == KikiScreenEdgeOverlayStyle.defaultBreathingDuration)

        let strong = KikiScreenEdgeOverlayStyle.screenEdge(glowIntensity: 1)

        #expect(strong.glowDepth > borderOnly.glowDepth)
        #expect(strong.cornerThickness > borderOnly.cornerThickness)
        #expect(strong.entryBurstLineWidthBoost > borderOnly.entryBurstLineWidthBoost)
        #expect(strong.breathingGlowScale > borderOnly.breathingGlowScale)
        #expect(strong.breathingLineWidthBoost > borderOnly.breathingLineWidthBoost)
        #expect(strong.breathingDuration == KikiScreenEdgeOverlayStyle.defaultBreathingDuration)
    }

    @MainActor
    @Test("Screen edge overlay controller is constructible and can hide")
    func screenEdgeOverlayControllerIsConstructibleAndCanHide() {
        let controller = KikiScreenEdgeOverlayController()
        #expect(!controller.isPresenting)

        controller.show(.lockStarted(title: "Locked", subtitle: "Testing"))
        #expect(controller.isPresenting)

        controller.updateStyle(.screenEdge(glowIntensity: 0.5))

        controller.hideImmediately()
        #expect(!controller.isPresenting)
    }

    @Test("A persistent edge ends its entry burst and fades its toast while continuing to breathe")
    func persistentOverlayTransitions() throws {
        let presentation = KikiScreenEdgeOverlayPresentation.lockStarted(toastDuration: 5)
        let style = KikiScreenEdgeOverlayStyle.default
        let transitions = KikiScreenEdgeOverlayTransition.scheduled(for: presentation, style: style)

        #expect(transitions.map(\.kind) == [.endEntryBurst, .fadeToast])
        #expect(transitions.map(\.delay) == [style.entryBurstDuration, presentation.toastDuration])

        let pulse = try #require(KikiScreenEdgeOverlayPulse(
            motion: presentation.motion, style: style, reduceMotion: false
        ))
        #expect(pulse == KikiScreenEdgeOverlayPulse(motion: .breathing, style: style, reduceMotion: false))
        #expect(pulse.halfCycle == style.breathingDuration / 2)
        #expect(pulse.minimumOpacity == style.breathingMinOpacity)
        #expect(pulse.maximumOpacity == style.breathingMaxOpacity)
        #expect(pulse.minimumGlowScale == 1)
        #expect(pulse.maximumGlowScale == 1 + style.breathingGlowScale)
    }

    @Test("Momentary edges can fade before or after the toast")
    func momentaryOverlayTransitions() {
        let style = KikiScreenEdgeOverlayStyle.default
        let unlock = KikiScreenEdgeOverlayPresentation.lockEnded()
        let warning = KikiScreenEdgeOverlayPresentation.warning(toastDuration: 1, edgeDuration: 1.2)

        let unlockTransitions = KikiScreenEdgeOverlayTransition.scheduled(for: unlock, style: style)
        #expect(unlockTransitions.map(\.kind) == [.endEntryBurst, .fadeEdge, .fadeToast])
        #expect(unlockTransitions.map(\.delay) == [style.entryBurstDuration, 1.5, 5])

        let warningTransitions = KikiScreenEdgeOverlayTransition.scheduled(for: warning, style: style)
        #expect(warningTransitions.map(\.kind) == [.fadeToast, .fadeEdge])
        #expect(warningTransitions.map(\.delay) == [1, 1.2])
    }

    @Test("Blink pulses at the blink cadence and steady mode has no pulse")
    func blinkAndSteadyMotion() throws {
        let style = KikiScreenEdgeOverlayStyle.default
        let blink = try #require(KikiScreenEdgeOverlayPulse(motion: .blink, style: style, reduceMotion: false))
        #expect(blink.halfCycle == style.blinkDuration)
        #expect(blink.minimumOpacity == 0.3)
        #expect(blink.maximumOpacity == 1)
        #expect(KikiScreenEdgeOverlayPulse(motion: .steady, style: style, reduceMotion: false) == nil)
    }

    @Test(
        "Reduce Motion disables repeating overlay effects",
        arguments: [KikiScreenEdgeOverlayMotion.breathing, .breathingWithEntryBurst, .blink, .steady]
    )
    func reduceMotionDisablesPulse(motion: KikiScreenEdgeOverlayMotion) {
        #expect(KikiScreenEdgeOverlayPulse(motion: motion, style: .default, reduceMotion: true) == nil)
    }

    @Test("The overlay has no frame polling view")
    func overlayHasNoFramePollingView() throws {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let sourceURL = packageRoot.appendingPathComponent("Sources/KikiOverlay/KikiOverlay.swift")
        let source = try String(contentsOf: sourceURL, encoding: .utf8)

        #expect(!source.contains("TimelineView"))
    }
}

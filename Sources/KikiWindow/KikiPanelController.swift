import AppKit
import SwiftUI

public struct KikiPanelConfiguration {
    public var title: String
    public var size: CGSize
    public var styleMask: NSWindow.StyleMask
    public var level: NSWindow.Level
    public var acceptsFirstMouse: Bool
    public var sizesToContent: Bool

    public static func hud(
        size: CGSize,
        acceptsFirstMouse: Bool = false,
        sizesToContent: Bool = false
    ) -> Self {
        Self(
            title: "",
            size: size,
            styleMask: [.borderless, .nonactivatingPanel],
            level: .floating,
            acceptsFirstMouse: acceptsFirstMouse,
            sizesToContent: sizesToContent
        )
    }

    public static func utility(
        title: String,
        size: CGSize,
        acceptsFirstMouse: Bool = false,
        sizesToContent: Bool = false
    ) -> Self {
        Self(
            title: title,
            size: size,
            styleMask: [.titled, .closable, .utilityWindow],
            level: .floating,
            acceptsFirstMouse: acceptsFirstMouse,
            sizesToContent: sizesToContent
        )
    }
}

@MainActor
public final class KikiPanelController<Content: View> {
    public let panel: NSPanel
    private let hostingView: NSHostingView<Content>
    private let sizesToContent: Bool

    public init(configuration: KikiPanelConfiguration, @ViewBuilder content: () -> Content) {
        let rootView = content()
        hostingView = configuration.acceptsFirstMouse
            ? KikiFirstClickHostingView(rootView: rootView)
            : NSHostingView(rootView: rootView)
        sizesToContent = configuration.sizesToContent
        let panel = ManagedPanel(
            contentRect: NSRect(origin: .zero, size: configuration.size),
            styleMask: configuration.styleMask,
            backing: .buffered,
            defer: false
        )
        self.panel = panel
        panel.title = configuration.title
        panel.level = configuration.level
        panel.isFloatingPanel = configuration.level == .floating
        panel.isReleasedWhenClosed = false
        if configuration.styleMask.contains(.nonactivatingPanel) {
            panel.hidesOnDeactivate = false
            panel.becomesKeyOnlyIfNeeded = true
        }
        if !configuration.styleMask.contains(.titled) {
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
        }
        hostingView.sizingOptions = sizesToContent ? [.intrinsicContentSize] : []
        panel.contentView = hostingView
        if sizesToContent {
            fitToContent()
        } else {
            panel.setContentSize(configuration.size)
        }
        panel.center()
    }

    public var isVisible: Bool { panel.isVisible }

    public func show() {
        if sizesToContent {
            fitToContent()
        }
        if panel.styleMask.contains(.nonactivatingPanel) {
            panel.orderFrontRegardless()
        } else {
            panel.makeKeyAndOrderFront(nil)
        }
    }

    public func close() {
        panel.close()
    }

    /// Updates the hosted view and reapplies content sizing when configured.
    public func updateContent(@ViewBuilder content: () -> Content) {
        hostingView.rootView = content()
        if sizesToContent {
            fitToContent()
        }
    }

    /// Fits the current SwiftUI content while keeping the panel's top-left corner fixed.
    public func fitToContent() {
        hostingView.layoutSubtreeIfNeeded()
        let size = hostingView.fittingSize
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return }
        let topLeft = NSPoint(x: panel.frame.minX, y: panel.frame.maxY)
        panel.setContentSize(size)
        panel.setFrameTopLeftPoint(topLeft)
    }

    private final class ManagedPanel: NSPanel {
        override var canBecomeKey: Bool { true }
    }
}

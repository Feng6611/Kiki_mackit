import AppKit
import KikiCore
import SwiftUI

public enum KikiAppActivation {
    @MainActor
    public static func activate() {
        KikiCore.KikiAppActivation.activate()
    }
}

/// Delivers the initial click to SwiftUI even when the window is inactive.
public final class KikiFirstClickHostingView<Content: View>: NSHostingView<Content> {
    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}

/// Reports changes to the AppKit window hosting a SwiftUI view.
public struct KikiWindowReader: NSViewRepresentable {
    private let onWindow: @MainActor (NSWindow?) -> Void

    public init(_ onWindow: @escaping @MainActor (NSWindow?) -> Void) {
        self.onWindow = onWindow
    }

    public func makeNSView(context: Context) -> NSView {
        let view = WindowProbe()
        view.onWindow = onWindow
        return view
    }

    public func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? WindowProbe)?.onWindow = onWindow
    }

    public static func dismantleNSView(_ nsView: NSView, coordinator: ()) {
        (nsView as? WindowProbe)?.disconnect()
    }

    final class WindowProbe: NSView {
        var onWindow: (@MainActor (NSWindow?) -> Void)?
        private var lastWindow: ObjectIdentifier?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            report(window)
        }

        func disconnect() {
            report(nil)
            onWindow = nil
        }

        private func report(_ window: NSWindow?) {
            let identity = window.map(ObjectIdentifier.init)
            guard identity != lastWindow else { return }
            lastWindow = identity
            onWindow?(window)
        }
    }
}

public extension View {
    func kikiWindowReader(_ onWindow: @escaping @MainActor (NSWindow?) -> Void) -> some View {
        background {
            KikiWindowReader(onWindow)
                .frame(width: 0, height: 0)
        }
    }
}

/// Temporarily extends a sheet's host downward while keeping its top edge fixed.
@MainActor
public final class KikiSheetHostFitter: ObservableObject {
    public weak var window: NSWindow?
    private weak var fittedWindow: NSWindow?
    private var originalHeight: CGFloat?

    public init() {}

    public func fit(sheetHeight: CGFloat) {
        guard let window, sheetHeight.isFinite, sheetHeight > 0 else { return }
        if fittedWindow !== window {
            restore()
        }

        var frame = window.frame
        let topInset = frame.height - window.contentLayoutRect.height
        var height = (sheetHeight + topInset).rounded(.up)
        if let visibleFrame = window.screen?.visibleFrame {
            height = min(height, frame.maxY - visibleFrame.minY)
        }
        guard height > frame.height else { return }

        if originalHeight == nil {
            fittedWindow = window
            originalHeight = frame.height
        }
        frame.origin.y = frame.maxY - height
        frame.size.height = height
        window.setFrame(frame, display: true)
    }

    /// Restores only the height, using the window's current top edge and width.
    public func restore() {
        defer {
            fittedWindow = nil
            originalHeight = nil
        }
        guard let window = fittedWindow, let originalHeight else { return }
        var frame = window.frame
        frame.origin.y = frame.maxY - originalHeight
        frame.size.height = originalHeight
        window.setFrame(frame, display: true)
    }
}

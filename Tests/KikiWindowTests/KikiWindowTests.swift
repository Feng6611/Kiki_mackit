import AppKit
@testable import KikiWindow
import SwiftUI
import Testing

struct KikiWindowTests {
    @MainActor
    @Test("Window reader reports each attachment and the final detachment")
    func windowReaderReportsAttachment() throws {
        let probe = KikiWindowReader.WindowProbe()
        let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        var reports: [NSWindow?] = []
        probe.onWindow = { reports.append($0) }
        let content = try #require(window.contentView)
        content.addSubview(probe)
        probe.viewDidMoveToWindow()
        probe.removeFromSuperview()
        probe.disconnect()

        #expect(reports.count == 2)
        #expect(reports.first.flatMap { $0 } === window)
        #expect(reports.last.flatMap { $0 } == nil)
    }

    @MainActor
    @Test("Sheet fitter clamps growth to the screen and restores height after a drag")
    func sheetFitterHonorsScreenAndPreservesDrag() throws {
        let visible = try #require(NSScreen.main).visibleFrame
        let window = NSWindow(
            contentRect: CGRect(x: visible.minX + 100, y: visible.minY + 150, width: 200, height: 180),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        let original = window.frame
        let fitter = KikiSheetHostFitter()
        fitter.window = window
        fitter.fit(sheetHeight: 100)
        #expect(window.frame == original)

        fitter.fit(sheetHeight: 250)
        #expect(window.frame.height >= 250)
        fitter.fit(sheetHeight: visible.height)
        #expect(abs(window.frame.maxY - original.maxY) < 1)
        #expect(abs(window.frame.minY - visible.minY) < 1)

        window.setFrameOrigin(CGPoint(x: window.frame.minX + 35, y: window.frame.minY + 28))
        let moved = window.frame
        fitter.restore()

        #expect(abs(window.frame.height - original.height) < 1)
        #expect(abs(window.frame.maxY - moved.maxY) < 1)
        #expect(window.frame.minX == moved.minX)
        #expect(window.frame.width == moved.width)
    }

    @MainActor
    @Test("HUD and utility panels apply first-click and content-sizing options")
    func panelPresets() {
        let hud = KikiPanelController(configuration: .hud(
            size: CGSize(width: 300, height: 200),
            acceptsFirstMouse: true,
            sizesToContent: true
        )) {
            Color.clear.frame(width: 130, height: 42)
        }
        #expect(hud.panel.styleMask == [.borderless, .nonactivatingPanel])
        #expect(hud.panel.level == .floating)
        #expect(hud.panel.isFloatingPanel)
        #expect(hud.panel.contentView?.acceptsFirstMouse(for: nil) == true)
        #expect(hud.panel.contentView?.frame.size == CGSize(width: 130, height: 42))

        hud.updateContent { Color.clear.frame(width: 170, height: 55) }
        #expect(hud.panel.contentView?.frame.size == CGSize(width: 170, height: 55))

        let utility = KikiPanelController(configuration: .utility(
            title: "Tools",
            size: CGSize(width: 300, height: 200)
        )) {
            Color.clear.frame(width: 130, height: 42)
        }
        #expect(utility.panel.styleMask.contains([.utilityWindow, .titled]))
        #expect(utility.panel.title == "Tools")
        #expect(utility.panel.contentView?.frame.size == CGSize(width: 300, height: 200))
    }

    @Test("Window configuration stores AppKit chrome settings")
    func windowConfigurationStoresChromeSettings() {
        let configuration = KikiWindowConfiguration.transparentUtility(
            title: "Welcome",
            size: CGSize(width: 480, height: 360),
            minimumSize: CGSize(width: 320, height: 240),
            frameAutosaveName: "KikiWindowTests.Welcome",
            hiddenButtons: .all
        )

        #expect(configuration.title == "Welcome")
        #expect(configuration.size == CGSize(width: 480, height: 360))
        #expect(configuration.minimumSize == CGSize(width: 320, height: 240))
        #expect(configuration.frameAutosaveName == "KikiWindowTests.Welcome")
        #expect(configuration.styleMask == [.borderless])
        #expect(configuration.titlebarAppearsTransparent)
        #expect(configuration.titleVisibility == .hidden)
        #expect(configuration.isMovableByWindowBackground)
        #expect(configuration.backgroundColor == .clear)
        #expect(configuration.contentCornerRadius == 20)
        #expect(configuration.hiddenButtons == .all)
    }

    @MainActor
    @Test("Transparent background and single window controller are constructible")
    func transparentBackgroundAndSingleWindowControllerAreConstructible() {
        let transparentBackground = Text("Window")
            .kikiTransparentWindowBackground(
                isMovableByWindowBackground: true,
                frameAutosaveName: "KikiWindowTests.Transparent"
            )

        let controller = KikiSingleWindowController(
            configuration: .utility(
                title: "Utility",
                size: CGSize(width: 320, height: 240)
            )
        ) {
            Text("Utility")
        }

        _ = transparentBackground
        #expect(!controller.isVisible)
    }

    @MainActor
    @Test("Desktop glass window background is constructible")
    func desktopGlassWindowBackgroundIsConstructible() {
        let glass = Text("Window")
            .kikiDesktopGlassWindowBackground(
                tint: .blue,
                tintOpacity: 0.12,
                isMovableByWindowBackground: true
            )

        let bridge = KikiDesktopGlassWindowBackground(tint: .blue, tintOpacity: 0.12)

        _ = glass
        _ = bridge
    }

    @MainActor
    @Test("Transparent utility applies rounded non-opaque content at runtime")
    func transparentUtilityAppliesRoundedContentAtRuntime() {
        let controller = KikiSingleWindowController(
            configuration: .transparentUtility(
                title: "Rounded Welcome",
                size: CGSize(width: 320, height: 240)
            )
        ) {
            Color.clear
        }

        controller.show()
        defer { controller.close() }

        #expect(controller.window?.isOpaque == false)
        #expect(controller.window?.styleMask == [.borderless])
        #expect(controller.window?.canBecomeKey == true)
        #expect(controller.window?.canBecomeMain == true)
        #expect(controller.window?.contentView?.layer?.cornerRadius == 20)
        #expect(controller.window?.contentView?.layer?.masksToBounds == true)
    }

    @MainActor
    @Test("Transparent utility repairs its clip when a sheet starts")
    func transparentUtilityRepairsItsClipWhenSheetStarts() {
        let controller = KikiSingleWindowController(
            configuration: .transparentUtility(
                title: "Rounded Welcome",
                size: CGSize(width: 320, height: 240)
            )
        ) {
            Color.clear
        }

        controller.show()
        defer { controller.close() }

        controller.window?.contentView?.layer?.cornerRadius = 0
        controller.windowWillBeginSheet(
            Notification(name: Notification.Name("KikiWindowTests.sheet"))
        )

        #expect(controller.window?.contentView?.layer?.cornerRadius == 20)
        #expect(controller.window?.contentView?.layer?.masksToBounds == true)
    }

    @MainActor
    @Test("First show centers a window whose autosave name has no stored frame")
    func firstShowCentersWhenAutosaveFrameIsMissing() throws {
        let screen = try #require(NSScreen.main)
        for name in ["KikiWindowTests.FreshFrame", ""] {
            UserDefaults.standard.removeObject(forKey: "NSWindow Frame \(name)")
            let controller = KikiSingleWindowController(
                configuration: .utility(
                    title: "Fresh",
                    size: CGSize(width: 300, height: 200),
                    frameAutosaveName: name
                )
            ) {
                Text("Fresh").frame(width: 300, height: 200)
            }
            controller.show()
            let window = try #require(controller.window)
            defer { controller.close() }

            #expect(abs(window.frame.midX - screen.visibleFrame.midX) < 1)
        }
    }
}

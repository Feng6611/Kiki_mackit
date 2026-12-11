import AppKit
@testable import KikiMenuBar
import SwiftUI
import Testing

@MainActor
private final class DropDelegateForwardingProbe: NSObject, NSWindowDelegate {
    var resizeNotificationCount = 0

    func windowDidResize(_ notification: Notification) {
        resizeNotificationCount += 1
    }
}

// Single ownership transfer from the test's MainActor to a detached task.
private final class ControllerOwner: @unchecked Sendable {
    private var controllers: [AnyObject]

    init(_ controllers: [AnyObject]) {
        self.controllers = controllers
    }

    func release() -> Bool {
        controllers.removeAll()
        return !Thread.isMainThread
    }
}

struct KikiMenuBarTests {
    @MainActor
    @Test("Menu item metadata is exposed for adapters")
    func menuItemMetadata() {
        let action = KikiMenuItem.action(title: "Settings", isEnabled: true) {}
        let disabledToggle = KikiMenuItem.toggle(title: "Enable", isOn: false, isEnabled: false) {}
        let link = KikiMenuItem.link(title: "Official", urlString: "https://example.com")
        let status = KikiMenuItem.status(title: "Ready")

        #expect(action.title == "Settings")
        #expect(action.isEnabled)
        #expect(disabledToggle.title == "Enable")
        #expect(!disabledToggle.isEnabled)
        #expect(link.title == "Official")
        #expect(link.isEnabled)
        #expect(status.title == "Ready")
        #expect(!status.isEnabled)
        #expect(KikiMenuItem.separator.title == nil)
    }

    @Test("Standard shortcuts map to macOS defaults")
    func standardShortcuts() {
        #expect(KikiMenuShortcut.settings.key == ",")
        #expect(KikiMenuShortcut.settings.modifiers == .command)
        #expect(KikiMenuShortcut.quit.key == "q")
        #expect(KikiMenuShortcut.quit.modifiers == .command)
    }

    @MainActor
    @Test("Convenience items build expected menu metadata")
    func convenienceItemsBuildExpectedMenuMetadata() throws {
        let menu = KikiMenuBuilder.menu(
            from: [
                .settings {},
                .quit(appName: "Kiki Test") {},
                .link(title: "Docs", urlString: "https://example.com"),
                .status(title: "Ready")
            ],
            title: "Kiki Test"
        )
        let settings = try #require(menu.item(at: 0))
        let quit = try #require(menu.item(at: 1))
        let link = try #require(menu.item(at: 2))
        let status = try #require(menu.item(at: 3))

        #expect(settings.title == "Settings…")
        #expect(settings.keyEquivalent == ",")
        #expect(settings.keyEquivalentModifierMask == .command)
        #expect(settings.isEnabled)

        #expect(quit.title == "Quit Kiki Test")
        #expect(quit.keyEquivalent == "q")
        #expect(quit.keyEquivalentModifierMask == .command)
        #expect(quit.isEnabled)

        #expect(link.title == "Docs")
        #expect(link.isEnabled)

        #expect(status.title == "Ready")
        #expect(!status.isEnabled)
    }

    @MainActor
    @Test("Toggle items map state and enabled flags into NSMenuItems")
    func toggleItemsMapStateAndEnabledFlagsIntoMenuItems() throws {
        let controller = KikiMenuBarController(title: "Kiki Test") {
            [
                .toggle(title: "Enabled Feature", isOn: true, isEnabled: true) {},
                .toggle(title: "Disabled Feature", isOn: false, isEnabled: false) {}
            ]
        }

        let menu = controller.makeMenu()
        let enabled = try #require(menu.item(at: 0))
        let disabled = try #require(menu.item(at: 1))

        #expect(enabled.state == .on)
        #expect(enabled.isEnabled)
        #expect(disabled.state == .off)
        #expect(!disabled.isEnabled)
    }

    @MainActor
    @Test("Status button active state is updateable")
    func statusButtonActiveStateIsUpdateable() {
        let controller = KikiMenuBarController(
            title: "Kiki Test",
            systemImageName: "keyboard"
        ) {
            [.status(title: "Ready")]
        }

        controller.updateButtonState(isActive: true)
        controller.updateButtonTint(.systemOrange)
        controller.updateButtonState(isActive: false)
        controller.updateButtonTint(nil)
        controller.updateButtonTooltip("Kiki Test: ready")
    }

    @MainActor
    @Test("Built menu retains action targets after rebuilding")
    func builtMenuRetainsActionTargetsAfterRebuilding() throws {
        var performCount = 0
        let controller = KikiMenuBarController(title: "Kiki Test") {
            [
                .action(title: "Run") {
                    performCount += 1
                }
            ]
        }

        let firstMenu = controller.makeMenu()
        _ = controller.makeMenu()

        let item = try #require(firstMenu.item(at: 0))
        let action = try #require(item.action)

        #expect(NSApp.sendAction(action, to: item.target, from: item))
        #expect(performCount == 1)
    }

    @Test("Pulse animation is a single gentle breath, scale-free under Reduce Motion")
    func pulseAnimationSpec() {
        let group = KikiMenuBarController.makePulseAnimation(reduceMotion: false)
        #expect(group.duration == 0.8)
        #expect(group.animations?.count == 2)
        let keyPaths = group.animations?.compactMap { ($0 as? CAKeyframeAnimation)?.keyPath } ?? []
        #expect(keyPaths.sorted() == ["opacity", "transform.scale"])

        let reduced = KikiMenuBarController.makePulseAnimation(reduceMotion: true)
        #expect(reduced.animations?.count == 1)
        #expect((reduced.animations?.first as? CAKeyframeAnimation)?.keyPath == "opacity")
    }

    @MainActor
    @Test("Pulse button is invocable and repeat calls do not throw")
    func pulseButtonIsInvocable() {
        let controller = KikiMenuBarController(
            title: "Kiki Test",
            systemImageName: "command"
        ) {
            [.status(title: "Ready")]
        }

        controller.pulseButton()
        controller.pulseButton()
    }

    @MainActor
    @Test("Popover builds SwiftUI content on first show only")
    func popoverBuildsContentLazily() {
        var builds = 0
        let controller = KikiMenuBarPopoverController(
            title: "Kiki Test",
            systemImageName: "bolt",
            popoverSize: CGSize(width: 240, height: 180)
        ) {
            let _ = builds += 1
            Text("Ready")
        }

        #expect(!controller.isShown)
        #expect(controller.makeContextMenu() == nil)
        #expect(builds == 0)
        controller.show()
        controller.close()
        controller.show()
        controller.close()
        #expect(builds == 1)
    }

    @MainActor
    @Test("Menu controllers can be released off the main thread")
    func releaseControllersOffMain() async throws {
        var menu: KikiMenuBarController? = KikiMenuBarController(title: "Kiki Test") { [] }
        var popover: KikiMenuBarPopoverController<Text>? = KikiMenuBarPopoverController(
            title: "Kiki Test",
            systemImageName: "bolt",
            popoverSize: CGSize(width: 240, height: 180),
            dropConfiguration: KikiMenuBarDropConfiguration(acceptedTypes: [.string], onDrop: { _ in true })
        ) {
            Text("Ready")
        }
        weak var weakMenu = menu
        weak var weakPopover = popover
        let owner = ControllerOwner([try #require(menu), try #require(popover)])
        menu = nil
        popover = nil

        let releasedOffMain = await Task.detached { owner.release() }.value
        #expect(releasedOffMain)
        #expect(weakMenu == nil)
        #expect(weakPopover == nil)
    }

    @MainActor
    @Test("Drop configuration accepts only declared pasteboard types")
    func dropConfigurationFiltersPasteboardTypes() {
        let configuration = KikiMenuBarDropConfiguration(
            acceptedTypes: [.string, .fileURL],
            onDrop: { _ in true }
        )

        #expect(configuration.accepts([.string]))
        #expect(configuration.accepts([.fileURL]))
        #expect(!configuration.accepts([NSPasteboard.PasteboardType("public.png")]))
        #expect(!configuration.accepts([]))
    }

    @MainActor
    @Test("Drop configuration dispatches supported pasteboards and preserves the host result")
    func dropConfigurationDispatchesHandler() {
        let pasteboard = NSPasteboard(name: .init("KikiMenuBarTests-\(UUID().uuidString)"))
        pasteboard.declareTypes([.string], owner: nil)
        pasteboard.setString("payload", forType: .string)

        var handledPasteboard: NSPasteboard?
        var handlerResult = true
        let configuration = KikiMenuBarDropConfiguration(
            acceptedTypes: [.string],
            onDrop: { board in
                handledPasteboard = board
                return handlerResult
            }
        )

        #expect(configuration.handleDrop(on: pasteboard))
        #expect(handledPasteboard === pasteboard)

        handlerResult = false
        #expect(!configuration.handleDrop(on: pasteboard))
        #expect(handledPasteboard === pasteboard)

        let rejected = KikiMenuBarDropConfiguration(
            acceptedTypes: [.fileURL],
            onDrop: { _ in
                Issue.record("Handler must not run for an unaccepted type")
                return true
            }
        )
        #expect(!rejected.handleDrop(on: pasteboard))
    }

    @MainActor
    @Test("Window drop delegate filters types and dispatches host callbacks")
    func dropWindowDelegateFiltersAndDispatches() {
        let button = NSStatusBarButton(frame: .zero)
        let pasteboard = NSPasteboard(name: .init("KikiMenuBarDelegateTests-\(UUID().uuidString)"))
        pasteboard.declareTypes([.string], owner: nil)
        pasteboard.setString("payload", forType: .string)

        var enteredCount = 0
        var exitedCount = 0
        var dropCount = 0
        var handlerResult = true
        let configuration = KikiMenuBarDropConfiguration(
            acceptedTypes: [.string],
            onDrop: { board in
                dropCount += 1
                #expect(board === pasteboard)
                return handlerResult
            },
            onDragEntered: { enteredCount += 1 },
            onDragExited: { exitedCount += 1 }
        )
        let destination = KikiMenuBarDropWindowDelegate(
            configuration: configuration,
            statusButton: button,
            originalDelegate: nil
        )

        #expect(destination.operationForDragEntry(with: [.string]) == .copy)
        #expect(destination.operationForDragUpdate(with: [.string]) == .copy)
        #expect(destination.prepareForDrop(pasteboardTypes: [.string]))
        #expect(destination.performDrop(on: pasteboard))
        #expect(dropCount == 1)
        #expect(enteredCount == 1)
        #expect(exitedCount == 0)
        #expect(!button.isHighlighted)

        handlerResult = false
        #expect(destination.operationForDragEntry(with: [.string]) == .copy)
        #expect(!destination.performDrop(on: pasteboard))
        #expect(dropCount == 2)

        _ = destination.operationForDragEntry(with: [.string])
        destination.draggingExited()
        #expect(exitedCount == 1)
        #expect(!button.isHighlighted)
        #expect(destination.operationForDragEntry(with: [.fileURL]).isEmpty)
        #expect(!destination.prepareForDrop(pasteboardTypes: [.fileURL]))
        #expect(enteredCount == 3)
    }

    @MainActor
    @Test("Window drop delegate forwards non-drag delegate messages")
    func dropWindowDelegateForwardsOtherWindowMessages() {
        let originalDelegate = DropDelegateForwardingProbe()
        let destination = KikiMenuBarDropWindowDelegate(
            configuration: KikiMenuBarDropConfiguration(acceptedTypes: [.string], onDrop: { _ in true }),
            statusButton: NSStatusBarButton(frame: .zero),
            originalDelegate: originalDelegate
        )
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        window.delegate = destination

        #expect(window.delegate?.responds(to: #selector(NSWindowDelegate.windowDidResize(_:))) == true)
        window.delegate?.windowDidResize?(Notification(name: NSWindow.didResizeNotification, object: window))
        #expect(originalDelegate.resizeNotificationCount == 1)

        window.delegate = originalDelegate
    }

    @MainActor
    @Test("Window drop delegate leaves the original delegate weakly held")
    func dropWindowDelegateDoesNotRetainOriginalDelegate() {
        var original: DropDelegateForwardingProbe? = DropDelegateForwardingProbe()
        let destination = KikiMenuBarDropWindowDelegate(
            configuration: KikiMenuBarDropConfiguration(acceptedTypes: [.string], onDrop: { _ in true }),
            statusButton: NSStatusBarButton(frame: .zero),
            originalDelegate: original
        )
        #expect(destination.originalDelegate != nil)
        original = nil
        #expect(destination.originalDelegate == nil)
    }

    @MainActor
    @Test("Window drop delegate installation restores the prior delegate on removal")
    func dropWindowDelegateInstallationRestoresPreviousDelegate() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 120, height: 80),
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        let button = NSStatusBarButton(frame: NSRect(x: 10, y: 12, width: 32, height: 24))
        window.contentView?.addSubview(button)
        let originalDelegate = DropDelegateForwardingProbe()
        window.delegate = originalDelegate
        let destination = KikiMenuBarDropWindowDelegate(
            configuration: KikiMenuBarDropConfiguration(acceptedTypes: [.string], onDrop: { _ in true }),
            statusButton: button,
            originalDelegate: window.delegate
        )

        destination.install(on: window, acceptedTypes: [.string])
        #expect(window.delegate === destination)
        destination.remove(from: window)
        #expect(window.delegate === originalDelegate)
    }

    @MainActor
    @Test("Window drop delegate only targets the status button bounds")
    func dropWindowDelegateTargetsOnlyStatusButton() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 120, height: 80),
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        let button = NSStatusBarButton(frame: NSRect(x: 10, y: 12, width: 32, height: 24))
        window.contentView?.addSubview(button)
        let destination = KikiMenuBarDropWindowDelegate(
            configuration: KikiMenuBarDropConfiguration(acceptedTypes: [.string], onDrop: { _ in true }),
            statusButton: button,
            originalDelegate: nil
        )
        let buttonBounds = button.convert(button.bounds, to: nil)

        #expect(destination.targetsStatusButton(at: NSPoint(x: buttonBounds.midX, y: buttonBounds.midY), in: window))
        #expect(!destination.targetsStatusButton(at: NSPoint(x: 100, y: 70), in: window))

        let otherWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 120, height: 80),
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        #expect(!destination.targetsStatusButton(at: NSPoint(x: buttonBounds.midX, y: buttonBounds.midY), in: otherWindow))
    }

    @MainActor
    @Test("Popover drop initializer and setter remain optional")
    func popoverDropConfigurationIsOptional() {
        let configuration = KikiMenuBarDropConfiguration(
            acceptedTypes: [.string],
            onDrop: { _ in true }
        )
        let controller = KikiMenuBarPopoverController(
            title: "Kiki Test",
            systemImageName: "bolt",
            popoverSize: CGSize(width: 100, height: 40),
            dropConfiguration: configuration
        ) {
            Text("Ready")
        }

        controller.setDropHandler(nil)
        #expect(!controller.isShown)
    }

    @MainActor
    @Test("Popover context menu uses the host items and standard shortcuts")
    func popoverContextMenuUsesHostItems() throws {
        let controller = KikiMenuBarPopoverController(
            title: "Kiki Test",
            systemImageName: "bolt",
            popoverSize: CGSize(width: 100, height: 40),
            contextMenuItems: {
                [
                    .settings(title: "设置…") {},
                    .about(title: "关于") {},
                    .separator,
                    .action(title: "退出", shortcut: .quit) {}
                ]
            }
        ) {
            Text("Ready")
        }

        let menu = try #require(controller.makeContextMenu())
        let settings = try #require(menu.item(at: 0))
        let about = try #require(menu.item(at: 1))
        let quit = try #require(menu.item(at: 3))
        #expect(settings.title == "设置…")
        #expect(settings.keyEquivalent == ",")
        #expect(settings.keyEquivalentModifierMask == .command)
        #expect(about.title == "关于")
        #expect(menu.item(at: 2)?.isSeparatorItem == true)
        #expect(quit.title == "退出")
        #expect(quit.keyEquivalent == "q")
        #expect(quit.keyEquivalentModifierMask == .command)
    }
}

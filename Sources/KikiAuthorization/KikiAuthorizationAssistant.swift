import AppKit
import ApplicationServices
import Foundation

@MainActor
public final class KikiAuthorizationAssistant {
    public static let shared = KikiAuthorizationAssistant()

    private let isAuthorized: @MainActor (KikiAuthorizationPanel) -> Bool
    private var overlayController: KikiAuthorizationOverlayWindowController?
    private var applicationObservers: [NSObjectProtocol] = []
    private var screenParametersObserver: NSObjectProtocol?
    private var axObservation: SettingsAXObservation?
    private var pendingSourceFrameInScreen: CGRect?
    private var didPresentOverlay = false
    private(set) var authorizationPollTimer: Timer?
    private(set) var presentedPanel: KikiAuthorizationPanel?

    public init() {
        isAuthorized = { $0.isAuthorized }
    }

    init(isAuthorized: @escaping @MainActor (KikiAuthorizationPanel) -> Bool) {
        self.isAuthorized = isAuthorized
    }

    deinit {
        let timer = authorizationPollTimer
        let observers = applicationObservers
        let screenObserver = screenParametersObserver
        let observation = axObservation
        let overlay = overlayController
        // Keep the AX callback context alive until its main run loop source is removed.
        let cleanup = DispatchWorkItem {
            MainActor.assumeIsolated {
                timer?.invalidate()
                Self.removeObservers(application: observers, screen: screenObserver)
                observation?.stop()
                overlay?.close()
            }
        }
        DispatchQueue.main.async(execute: cleanup)
    }

    public func present(
        panel: KikiAuthorizationPanel,
        sourceFrameInScreen: CGRect? = nil,
        instruction: String? = nil,
        trustNote: String? = nil,
        tint: NSColor = .controlAccentColor
    ) {
        present(
            panel: panel,
            hostApp: .current(),
            sourceFrameInScreen: sourceFrameInScreen,
            instruction: instruction,
            trustNote: trustNote,
            tint: tint
        )
    }

    public func present(
        panel: KikiAuthorizationPanel,
        hostApp: KikiAuthorizationHostApp,
        sourceFrameInScreen: CGRect? = nil,
        instruction: String? = nil,
        trustNote: String? = nil,
        tint: NSColor = .controlAccentColor
    ) {
        dismiss()

        pendingSourceFrameInScreen = sourceFrameInScreen
        overlayController = KikiAuthorizationOverlayWindowController(
            hostApp: hostApp,
            panel: panel,
            instruction: instruction,
            trustNote: trustNote,
            tint: tint
        )

        beginAuthorizationPolling(for: panel)
        startTrackingSystemSettings()
        openSettings(for: panel)
    }

    public func openSettings(for panel: KikiAuthorizationPanel) {
        NSWorkspace.shared.open(panel.settingsURL)
    }

    public func dismiss() {
        Self.removeObservers(application: applicationObservers, screen: screenParametersObserver)
        applicationObservers.removeAll()
        screenParametersObserver = nil

        stopAuthorizationPolling()
        tearDownAXObserver()
        overlayController?.close()
        overlayController = nil
        pendingSourceFrameInScreen = nil
        presentedPanel = nil
        didPresentOverlay = false
    }

    private static func removeObservers(application: [NSObjectProtocol], screen: NSObjectProtocol?) {
        let workspaceNotifications = NSWorkspace.shared.notificationCenter
        for observer in application {
            workspaceNotifications.removeObserver(observer)
        }
        if let screen {
            NotificationCenter.default.removeObserver(screen)
        }
    }

    func beginAuthorizationPolling(for panel: KikiAuthorizationPanel) {
        stopAuthorizationPolling()
        presentedPanel = panel
        startAuthorizationPolling(panel: panel)
    }

    private func startAuthorizationPolling(panel: KikiAuthorizationPanel) {
        guard authorizationPollTimer == nil else { return }

        // The permission APIs don't notify us when their switch changes in System Settings.
        authorizationPollTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.presentedPanel == panel else { return }
                if self.isAuthorized(panel) {
                    self.dismiss()
                }
            }
        }
    }

    private func stopAuthorizationPolling() {
        authorizationPollTimer?.invalidate()
        authorizationPollTimer = nil
    }

    private func startTrackingSystemSettings() {
        applicationObservers = [
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
        ].map { name in
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) {
                [weak self] notification in
                guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                    as? NSRunningApplication else { return }

                MainActor.assumeIsolated {
                    self?.handleApplicationLifecycle(
                        event: notification.name,
                        bundleIdentifier: application.bundleIdentifier,
                        processID: application.processIdentifier
                    )
                }
            }
        }

        screenParametersObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshOverlayPosition()
            }
        }

        installAXObserverIfPossible()
        refreshOverlayPosition()
    }

    func handleApplicationLifecycle(event: Notification.Name, bundleIdentifier: String?, processID: pid_t) {
        guard let panel = presentedPanel else { return }
        let isSettings = bundleIdentifier == KikiAuthorizationSettingsWindowLocator.bundleIdentifier
        let isActivation = event == NSWorkspace.didActivateApplicationNotification

        if isSettings && event == NSWorkspace.didTerminateApplicationNotification {
            stopAuthorizationPolling()
            if axObservation?.processID == processID {
                tearDownAXObserver()
            }
            overlayController?.hide()
            return
        }

        let settingsOpened = isSettings && (isActivation || event == NSWorkspace.didLaunchApplicationNotification)
        let hostActivated = isActivation && processID == ProcessInfo.processInfo.processIdentifier
        if (settingsOpened || hostActivated) && isAuthorized(panel) {
            dismiss()
            return
        }
        if settingsOpened {
            startAuthorizationPolling(panel: panel)
        }

        if settingsOpened || isActivation {
            refreshAXObserverRegistrationIfNeeded()
            refreshOverlayPosition()
        }
    }

    private func refreshAXObserverRegistrationIfNeeded() {
        guard overlayController != nil, let settingsApp = NSRunningApplication
            .runningApplications(withBundleIdentifier: KikiAuthorizationSettingsWindowLocator.bundleIdentifier)
            .first else {
            return
        }

        if axObservation?.processID == settingsApp.processIdentifier {
            return
        }

        tearDownAXObserver()
        installAXObserverIfPossible()
    }

    private func installAXObserverIfPossible() {
        guard let settingsApp = NSRunningApplication
            .runningApplications(withBundleIdentifier: KikiAuthorizationSettingsWindowLocator.bundleIdentifier)
            .first else {
            return
        }

        axObservation = SettingsAXObservation.start(processID: settingsApp.processIdentifier) { [weak self] in
            self?.refreshOverlayPosition()
        }
    }

    private func tearDownAXObserver() {
        axObservation?.stop()
        axObservation = nil
    }

    private func refreshOverlayPosition() {
        guard let overlayController else { return }
        guard let snapshot = KikiAuthorizationSettingsWindowLocator.frontmostWindow() else {
            overlayController.hide()
            return
        }

        if didPresentOverlay {
            overlayController.updatePosition(
                settingsFrame: snapshot.frame,
                visibleFrame: snapshot.visibleFrame
            )
            return
        }

        overlayController.present(
            from: pendingSourceFrameInScreen,
            settingsFrame: snapshot.frame,
            visibleFrame: snapshot.visibleFrame
        )
        didPresentOverlay = true
    }
}

// The callback context outlives registration and holds the assistant weakly via onChange.
@MainActor
private final class SettingsAXObservation {
    private static let notifications: [CFString] = [
        kAXMovedNotification as CFString,
        kAXResizedNotification as CFString,
        kAXWindowMovedNotification as CFString,
        kAXWindowResizedNotification as CFString,
    ]

    let processID: pid_t
    private let observer: AXObserver
    private let appElement: AXUIElement
    private let onChange: @MainActor () -> Void

    private init(processID: pid_t, observer: AXObserver, onChange: @escaping @MainActor () -> Void) {
        self.processID = processID
        self.observer = observer
        self.appElement = AXUIElementCreateApplication(processID)
        self.onChange = onChange
    }

    static func start(processID: pid_t, onChange: @escaping @MainActor () -> Void) -> SettingsAXObservation? {
        let callback: AXObserverCallback = { _, _, _, refcon in
            guard let refcon else { return }
            MainActor.assumeIsolated {
                let observation = Unmanaged<SettingsAXObservation>.fromOpaque(refcon).takeUnretainedValue()
                observation.onChange()
            }
        }

        var observer: AXObserver?
        guard AXObserverCreate(processID, callback, &observer) == .success, let observer else { return nil }

        let observation = SettingsAXObservation(processID: processID, observer: observer, onChange: onChange)
        let refcon = Unmanaged.passUnretained(observation).toOpaque()
        var didRegister = false
        for notification in notifications {
            let result = AXObserverAddNotification(observer, observation.appElement, notification, refcon)
            if result == .success || result == .notificationAlreadyRegistered {
                didRegister = true
            }
        }
        guard didRegister else { return nil }

        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        return observation
    }

    func stop() {
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        for notification in Self.notifications {
            AXObserverRemoveNotification(observer, appElement, notification)
        }
    }
}

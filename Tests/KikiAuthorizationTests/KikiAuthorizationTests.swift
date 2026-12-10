import AppKit
@testable import KikiAuthorization
import Testing

struct KikiAuthorizationTests {
    @Test("Authorization panels expose stable System Settings URLs")
    func authorizationPanelURLs() {
        #expect(
            KikiAuthorizationPanel.accessibility.settingsURL.absoluteString
                == "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
        )
        #expect(
            KikiAuthorizationPanel.screenRecording.settingsURL.absoluteString
                == "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture"
        )
    }

    @Test("Authorization panels expose user-facing titles and icons")
    func authorizationPanelLabels() {
        #expect(KikiAuthorizationPanel.accessibility.title == "Accessibility")
        #expect(KikiAuthorizationPanel.accessibility.systemImage == "accessibility")
        #expect(KikiAuthorizationPanel.screenRecording.title == "Screen Recording")
        #expect(KikiAuthorizationPanel.screenRecording.systemImage == "rectangle.on.rectangle")
    }

    @MainActor
    @Test("Authorization host app can be supplied by the caller")
    func hostAppCanBeSuppliedByCaller() {
        let icon = NSImage(size: NSSize(width: 32, height: 32))
        let url = URL(fileURLWithPath: "/Applications/Test.app")
        let hostApp = KikiAuthorizationHostApp(
            displayName: "Test",
            bundleURL: url,
            icon: icon
        )

        #expect(hostApp.displayName == "Test")
        #expect(hostApp.bundleURL == url)
        #expect(hostApp.icon === icon)
    }

    @MainActor
    @Test("Authorization assistant shared instance is available")
    func assistantSharedInstanceIsAvailable() {
        _ = KikiAuthorizationAssistant.shared
    }

    @MainActor
    @Test("Terminating System Settings invalidates the poll timer and preserves the pending panel")
    func settingsTerminationStopsPolling() throws {
        let assistant = KikiAuthorizationAssistant(isAuthorized: { _ in false })
        assistant.beginAuthorizationPolling(for: .accessibility)
        let timer = try #require(assistant.authorizationPollTimer)
        defer { assistant.dismiss() }

        assistant.handleApplicationLifecycle(
            event: NSWorkspace.didTerminateApplicationNotification,
            bundleIdentifier: KikiAuthorizationSettingsWindowLocator.bundleIdentifier,
            processID: 42
        )

        #expect(!timer.isValid)
        #expect(assistant.authorizationPollTimer == nil)
        #expect(assistant.presentedPanel == .accessibility)
    }

    @MainActor
    @Test("Opening System Settings again resumes polling if permission is missing", arguments: [false, true])
    func settingsReopeningResumesPolling(activated: Bool) throws {
        let assistant = KikiAuthorizationAssistant(isAuthorized: { _ in false })
        assistant.beginAuthorizationPolling(for: .accessibility)
        let originalTimer = try #require(assistant.authorizationPollTimer)
        defer { assistant.dismiss() }
        let settings = KikiAuthorizationSettingsWindowLocator.bundleIdentifier
        assistant.handleApplicationLifecycle(
            event: NSWorkspace.didTerminateApplicationNotification, bundleIdentifier: settings, processID: 42
        )

        assistant.handleApplicationLifecycle(
            event: activated ? NSWorkspace.didActivateApplicationNotification : NSWorkspace.didLaunchApplicationNotification,
            bundleIdentifier: settings,
            processID: 43
        )

        let resumedTimer = try #require(assistant.authorizationPollTimer)
        #expect(resumedTimer.isValid)
        #expect(resumedTimer !== originalTimer)
        #expect(assistant.presentedPanel == .accessibility)
    }

    @MainActor
    @Test("Settings relaunch dismisses the pending panel if permission was granted")
    func settingsRelaunchDismissesAuthorizedPanel() {
        let assistant = KikiAuthorizationAssistant(isAuthorized: { $0 == .accessibility })
        assistant.beginAuthorizationPolling(for: .accessibility)
        defer { assistant.dismiss() }
        let settings = KikiAuthorizationSettingsWindowLocator.bundleIdentifier
        assistant.handleApplicationLifecycle(
            event: NSWorkspace.didTerminateApplicationNotification, bundleIdentifier: settings, processID: 42
        )

        assistant.handleApplicationLifecycle(
            event: NSWorkspace.didLaunchApplicationNotification, bundleIdentifier: settings, processID: 43
        )

        #expect(assistant.authorizationPollTimer == nil)
        #expect(assistant.presentedPanel == nil)
    }

    @MainActor
    @Test("Activating the host or System Settings checks permission immediately", arguments: [false, true])
    func activationDismissesAuthorizedPanel(settingsActivated: Bool) throws {
        let assistant = KikiAuthorizationAssistant(isAuthorized: { $0 == .screenRecording })
        assistant.beginAuthorizationPolling(for: .screenRecording)
        let timer = try #require(assistant.authorizationPollTimer)
        defer { assistant.dismiss() }

        assistant.handleApplicationLifecycle(
            event: NSWorkspace.didActivateApplicationNotification,
            bundleIdentifier: settingsActivated ? KikiAuthorizationSettingsWindowLocator.bundleIdentifier : nil,
            processID: settingsActivated ? 42 : ProcessInfo.processInfo.processIdentifier
        )

        #expect(!timer.isValid)
        #expect(assistant.authorizationPollTimer == nil)
        #expect(assistant.presentedPanel == nil)
    }

    @MainActor
    @Test("Dismissing authorization invalidates the timer and clears the pending panel")
    func dismissClearsPollingState() throws {
        let assistant = KikiAuthorizationAssistant()
        assistant.beginAuthorizationPolling(for: .screenRecording)
        let timer = try #require(assistant.authorizationPollTimer)

        assistant.dismiss()
        assistant.handleApplicationLifecycle(
            event: NSWorkspace.didLaunchApplicationNotification,
            bundleIdentifier: KikiAuthorizationSettingsWindowLocator.bundleIdentifier,
            processID: 43
        )

        #expect(!timer.isValid)
        #expect(assistant.authorizationPollTimer == nil)
        #expect(assistant.presentedPanel == nil)
    }

    @MainActor
    @Test("Releasing an independently created assistant cleans up its timer")
    func deinitInvalidatesPollTimer() async throws {
        var assistant: KikiAuthorizationAssistant? = KikiAuthorizationAssistant()
        assistant?.beginAuthorizationPolling(for: .accessibility)
        let timer = try #require(assistant?.authorizationPollTimer)
        assistant = nil

        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }

        #expect(!timer.isValid)
    }
}

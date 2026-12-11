import AppKit
import KikiCore
import Foundation
import OSLog

public enum KikiTriggerCorner: String, CaseIterable, Identifiable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .topLeft:
            return KikiLocalization.string("Top Left", module: .module)
        case .topRight:
            return KikiLocalization.string("Top Right", module: .module)
        case .bottomLeft:
            return KikiLocalization.string("Bottom Left", module: .module)
        case .bottomRight:
            return KikiLocalization.string("Bottom Right", module: .module)
        }
    }
}

public struct KikiTriggerCornerConfiguration: Equatable {
    public static let `default` = KikiTriggerCornerConfiguration()
    public static let disabled = KikiTriggerCornerConfiguration(isEnabled: false)

    public var isEnabled: Bool
    public var corner: KikiTriggerCorner
    public var edgeSize: CGFloat
    public var dwellDuration: TimeInterval
    public var cooldownDuration: TimeInterval
    /// Retained for source compatibility. Monitoring uses pointer events.
    public var pollingInterval: TimeInterval

    public init(
        isEnabled: Bool = true,
        corner: KikiTriggerCorner = .topRight,
        edgeSize: CGFloat = 32,
        dwellDuration: TimeInterval = 0.45,
        cooldownDuration: TimeInterval = 1.5,
        pollingInterval: TimeInterval = 0.08
    ) {
        self.isEnabled = isEnabled
        self.corner = corner
        self.edgeSize = max(1, edgeSize)
        self.dwellDuration = max(0, dwellDuration)
        self.cooldownDuration = max(0, cooldownDuration)
        self.pollingInterval = max(0.016, pollingInterval)
    }
}

public enum KikiTriggerCornerGeometry {
    public static func contains(
        point: CGPoint,
        screenFrames: [CGRect],
        corner: KikiTriggerCorner,
        edgeSize: CGFloat
    ) -> Bool {
        let size = max(1, edgeSize)

        return screenFrames.contains { frame in
            cornerRect(in: frame, corner: corner, edgeSize: size).contains(point)
        }
    }

    public static func cornerRect(
        in frame: CGRect,
        corner: KikiTriggerCorner,
        edgeSize: CGFloat
    ) -> CGRect {
        let size = max(1, edgeSize)

        switch corner {
        case .topLeft:
            return CGRect(
                x: frame.minX,
                y: frame.maxY - size,
                width: size,
                height: size
            )
        case .topRight:
            return CGRect(
                x: frame.maxX - size,
                y: frame.maxY - size,
                width: size,
                height: size
            )
        case .bottomLeft:
            return CGRect(
                x: frame.minX,
                y: frame.minY,
                width: size,
                height: size
            )
        case .bottomRight:
            return CGRect(
                x: frame.maxX - size,
                y: frame.minY,
                width: size,
                height: size
            )
        }
    }
}

public struct KikiTriggerCornerActivationState {
    private var enteredAt: Date?
    private var isArmed = true
    private var cooldownUntil: Date?

    public init() {}

    public mutating func reset() {
        enteredAt = nil
        isArmed = true
        cooldownUntil = nil
    }

    public mutating func disarmUntilExit() {
        enteredAt = nil
        isArmed = false
        cooldownUntil = nil
    }

    func nextEvaluation(dwellDuration: TimeInterval) -> Date? {
        guard isArmed, let enteredAt else { return nil }
        return enteredAt.addingTimeInterval(max(0, dwellDuration))
    }

    public mutating func update(
        isInsideCorner: Bool,
        now: Date,
        dwellDuration: TimeInterval,
        cooldownDuration: TimeInterval
    ) -> Bool {
        guard isInsideCorner else {
            enteredAt = nil
            isArmed = true
            return false
        }

        if let cooldownUntil {
            guard now >= cooldownUntil else {
                if isArmed, enteredAt == nil {
                    enteredAt = cooldownUntil
                }
                return false
            }
            self.cooldownUntil = nil
        }

        guard isArmed else {
            return false
        }

        guard let enteredAt else {
            self.enteredAt = now
            return false
        }

        guard now.timeIntervalSince(enteredAt) >= max(0, dwellDuration) else {
            return false
        }

        self.enteredAt = nil
        isArmed = false
        cooldownUntil = now.addingTimeInterval(max(0, cooldownDuration))
        return true
    }
}

@MainActor
public final class KikiTriggerCornerMonitor {
    public typealias ConfigurationProvider = () -> KikiTriggerCornerConfiguration
    public typealias MouseLocationProvider = () -> CGPoint
    public typealias ScreenFramesProvider = () -> [CGRect]
    public typealias TriggerHandler = (_ corner: KikiTriggerCorner) -> Void

    private let configurationProvider: ConfigurationProvider
    private let mouseLocationProvider: MouseLocationProvider
    private let screenFramesProvider: ScreenFramesProvider?
    private let onTrigger: TriggerHandler
    private let logger: Logger
    private var activationState = KikiTriggerCornerActivationState()
    private var lastWasInsideCorner = false
    private var cachedScreenFrames: [CGRect] = []
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var screenObserver: NSObjectProtocol?
    private(set) var dwellTimer: Timer?
    private var dwellDeadline: Date?

    public convenience init(
        configuration: KikiTriggerCornerConfiguration = .default,
        mouseLocationProvider: @escaping MouseLocationProvider = { NSEvent.mouseLocation },
        screenFramesProvider: ScreenFramesProvider? = nil,
        onTrigger: @escaping () -> Void
    ) {
        self.init(
            configurationProvider: { configuration },
            mouseLocationProvider: mouseLocationProvider,
            screenFramesProvider: screenFramesProvider,
            onTrigger: { _ in onTrigger() }
        )
    }

    public convenience init(
        configuration: KikiTriggerCornerConfiguration = .default,
        mouseLocationProvider: @escaping MouseLocationProvider = { NSEvent.mouseLocation },
        screenFramesProvider: ScreenFramesProvider? = nil,
        onTrigger: @escaping TriggerHandler
    ) {
        self.init(
            configurationProvider: { configuration },
            mouseLocationProvider: mouseLocationProvider,
            screenFramesProvider: screenFramesProvider,
            onTrigger: onTrigger
        )
    }

    public convenience init(
        configurationProvider: @escaping ConfigurationProvider,
        mouseLocationProvider: @escaping MouseLocationProvider = { NSEvent.mouseLocation },
        screenFramesProvider: ScreenFramesProvider? = nil,
        onTrigger: @escaping () -> Void
    ) {
        self.init(
            configurationProvider: configurationProvider,
            mouseLocationProvider: mouseLocationProvider,
            screenFramesProvider: screenFramesProvider,
            onTrigger: { _ in onTrigger() }
        )
    }

    public init(
        configurationProvider: @escaping ConfigurationProvider,
        mouseLocationProvider: @escaping MouseLocationProvider = { NSEvent.mouseLocation },
        screenFramesProvider: ScreenFramesProvider? = nil,
        onTrigger: @escaping TriggerHandler
    ) {
        self.configurationProvider = configurationProvider
        self.mouseLocationProvider = mouseLocationProvider
        self.screenFramesProvider = screenFramesProvider
        self.onTrigger = onTrigger
        self.logger = Logger(subsystem: "dev.kkuk.kiki", category: "TriggerCorner")
    }

    deinit {
        Self.removeMonitors(globalMonitor, localMonitor, screenObserver, dwellTimer)
    }

    public private(set) var isRunning = false

    public func disarmUntilExit() {
        activationState.disarmUntilExit()
        cancelDwell()
    }

    public func start() {
        guard !isRunning else { return }

        isRunning = true
        if screenFramesProvider == nil {
            cachedScreenFrames = NSScreen.screens.map(\.frame)
            screenObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.isRunning else { return }
                    self.cachedScreenFrames = NSScreen.screens.map(\.frame)
                    self.evaluate()
                }
            }
        }

        disarmUntilExit()
        lastWasInsideCorner = false
        evaluate()

        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged]
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isRunning else { return }
                self.evaluate()
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            MainActor.assumeIsolated {
                if let self, self.isRunning {
                    self.evaluate()
                }
            }
            return event
        }
        let configuration = configurationProvider()
        logger.info("Trigger corner monitor started. enabled=\(configuration.isEnabled), corner=\(configuration.corner.rawValue, privacy: .public)")
    }

    public func stop() {
        let wasRunning = isRunning
        isRunning = false
        Self.removeMonitors(globalMonitor, localMonitor, screenObserver, dwellTimer)
        globalMonitor = nil
        localMonitor = nil
        screenObserver = nil
        dwellTimer = nil
        dwellDeadline = nil
        activationState.reset()
        lastWasInsideCorner = false

        if wasRunning {
            logger.info("Trigger corner monitor stopped.")
        }
    }

    /// Call after changing values read by the configuration provider to apply
    /// them immediately, including cancelling a pending dwell when disabled.
    public func configurationDidChange() {
        guard isRunning else { return }
        evaluate()
    }

    private nonisolated static func removeMonitors(
        _ global: Any?, _ local: Any?, _ screen: NSObjectProtocol?, _ timer: Timer?
    ) {
        let remove = { @MainActor in
            if let global { NSEvent.removeMonitor(global) }
            if let local { NSEvent.removeMonitor(local) }
            if let screen { NotificationCenter.default.removeObserver(screen) }
            timer?.invalidate()
        }
        if Thread.isMainThread {
            MainActor.assumeIsolated { remove() }
        } else {
            DispatchQueue.main.async { remove() }
        }
    }

    private func cancelDwell() {
        dwellTimer?.invalidate()
        dwellTimer = nil
        dwellDeadline = nil
    }

    private func scheduleDwell(until deadline: Date, now: Date) {
        guard deadline != dwellDeadline else { return }
        cancelDwell()
        let timer = Timer(timeInterval: max(0, deadline.timeIntervalSince(now)), repeats: false) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self, self.dwellTimer === timer else { return }
                self.cancelDwell()
                self.evaluate()
            }
        }
        dwellTimer = timer
        dwellDeadline = deadline
        RunLoop.main.add(timer, forMode: .common)
    }

    public func evaluate(now: Date = Date()) {
        evaluate(point: mouseLocationProvider(), now: now)
    }

    public func evaluate(point: CGPoint, now: Date = Date()) {
        let configuration = configurationProvider()
        guard configuration.isEnabled else {
            activationState.reset()
            lastWasInsideCorner = false
            cancelDwell()
            return
        }

        let screenFrames = screenFramesProvider?()
            ?? (isRunning ? cachedScreenFrames : NSScreen.screens.map(\.frame))
        let isInsideCorner = KikiTriggerCornerGeometry.contains(
            point: point,
            screenFrames: screenFrames,
            corner: configuration.corner,
            edgeSize: configuration.edgeSize
        )

        if isInsideCorner != lastWasInsideCorner {
            if isInsideCorner {
                logger.info("Pointer entered trigger corner. corner=\(configuration.corner.rawValue, privacy: .public), point=\(point.debugDescription, privacy: .public), screens=\(screenFrames.count)")
            } else {
                logger.info("Pointer exited trigger corner. corner=\(configuration.corner.rawValue, privacy: .public), point=\(point.debugDescription, privacy: .public)")
            }
            lastWasInsideCorner = isInsideCorner
        }

        if activationState.update(
            isInsideCorner: isInsideCorner,
            now: now,
            dwellDuration: configuration.dwellDuration,
            cooldownDuration: configuration.cooldownDuration
        ) {
            cancelDwell()
            logger.info("Trigger corner dwell completed. corner=\(configuration.corner.rawValue, privacy: .public)")
            onTrigger(configuration.corner)
        } else if isRunning, isInsideCorner,
                  let deadline = activationState.nextEvaluation(dwellDuration: configuration.dwellDuration) {
            scheduleDwell(until: deadline, now: now)
        } else {
            cancelDwell()
        }
    }
}

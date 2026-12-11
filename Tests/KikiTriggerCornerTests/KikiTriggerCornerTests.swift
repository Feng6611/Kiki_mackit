import CoreGraphics
import KikiCore
import XCTest
@testable import KikiTriggerCorner

@MainActor
final class KikiTriggerCornerTests: XCTestCase {
    func testGeometryHandlesMultipleScreens() {
        let frames = [
            CGRect(x: 0, y: 0, width: 100, height: 100),
            CGRect(x: 100, y: 0, width: 100, height: 100)
        ]

        XCTAssertTrue(
            KikiTriggerCornerGeometry.contains(
                point: CGPoint(x: 198, y: 98),
                screenFrames: frames,
                corner: .topRight,
                edgeSize: 12
            )
        )
        XCTAssertFalse(
            KikiTriggerCornerGeometry.contains(
                point: CGPoint(x: 150, y: 50),
                screenFrames: frames,
                corner: .topRight,
                edgeSize: 12
            )
        )
    }

    func testActivationRequiresDwellAndExitToRearm() {
        var activation = KikiTriggerCornerActivationState()
        let start = Date(timeIntervalSince1970: 0)

        XCTAssertFalse(
            activation.update(
                isInsideCorner: true,
                now: start,
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertFalse(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(0.44),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertTrue(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(0.46),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertFalse(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(2.2),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )

        XCTAssertFalse(
            activation.update(
                isInsideCorner: false,
                now: start.addingTimeInterval(2.3),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertFalse(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(2.4),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertTrue(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(2.9),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
    }

    func testActivationCanWaitForExitBeforeArming() {
        var activation = KikiTriggerCornerActivationState()
        let start = Date(timeIntervalSince1970: 0)

        activation.disarmUntilExit()

        XCTAssertFalse(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(1),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertFalse(
            activation.update(
                isInsideCorner: false,
                now: start.addingTimeInterval(1.1),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertFalse(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(1.2),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
        XCTAssertTrue(
            activation.update(
                isInsideCorner: true,
                now: start.addingTimeInterval(1.7),
                dwellDuration: 0.45,
                cooldownDuration: 1.5
            )
        )
    }

    func testMonitorCallsHandlerAfterDwell() {
        var pointer = CGPoint(x: 99, y: 99)
        var triggeredCorners: [KikiTriggerCorner] = []
        let monitor = KikiTriggerCornerMonitor(
            configuration: KikiTriggerCornerConfiguration(corner: .topRight),
            mouseLocationProvider: { pointer },
            screenFramesProvider: { [CGRect(x: 0, y: 0, width: 100, height: 100)] },
            onTrigger: { corner in
                triggeredCorners.append(corner)
            }
        )
        let start = Date(timeIntervalSince1970: 0)

        monitor.evaluate(now: start)
        monitor.evaluate(now: start.addingTimeInterval(0.44))
        XCTAssertTrue(triggeredCorners.isEmpty)

        monitor.evaluate(now: start.addingTimeInterval(0.46))
        XCTAssertEqual(triggeredCorners, [.topRight])

        monitor.evaluate(now: start.addingTimeInterval(2.2))
        XCTAssertEqual(triggeredCorners, [.topRight])

        pointer = CGPoint(x: 50, y: 50)
        monitor.evaluate(now: start.addingTimeInterval(2.3))
        pointer = CGPoint(x: 99, y: 99)
        monitor.evaluate(now: start.addingTimeInterval(2.4))
        monitor.evaluate(now: start.addingTimeInterval(2.9))

        XCTAssertEqual(triggeredCorners, [.topRight, .topRight])
    }

    func testMonitorReadsDynamicConfiguration() {
        var configuration = KikiTriggerCornerConfiguration(
            isEnabled: false,
            corner: .topRight,
            dwellDuration: 0.2
        )
        var triggerCount = 0
        let monitor = KikiTriggerCornerMonitor(
            configurationProvider: { configuration },
            mouseLocationProvider: { CGPoint(x: 1, y: 1) },
            screenFramesProvider: { [CGRect(x: 0, y: 0, width: 100, height: 100)] },
            onTrigger: {
                triggerCount += 1
            }
        )
        let start = Date(timeIntervalSince1970: 0)

        monitor.evaluate(now: start)
        monitor.evaluate(now: start.addingTimeInterval(1))
        XCTAssertEqual(triggerCount, 0)

        configuration.isEnabled = true
        configuration.corner = .bottomLeft

        monitor.evaluate(now: start.addingTimeInterval(1.1))
        monitor.evaluate(now: start.addingTimeInterval(1.31))
        XCTAssertEqual(triggerCount, 1)
    }

    func testRunningMonitorArmsOneTimerAndCancelsItWhenNoLongerEligible() throws {
        let outside = CGPoint(x: 50, y: 50)
        let inside = CGPoint(x: 99, y: 99)
        var configuration = KikiTriggerCornerConfiguration(dwellDuration: 10)
        let monitor = KikiTriggerCornerMonitor(
            configurationProvider: { configuration },
            mouseLocationProvider: { outside },
            screenFramesProvider: { [CGRect(x: 0, y: 0, width: 100, height: 100)] },
            onTrigger: { XCTFail("No dwell should complete") }
        )
        monitor.start()
        defer { monitor.stop() }

        XCTAssertTrue(monitor.isRunning)
        XCTAssertNil(monitor.dwellTimer)
        let start = Date()
        monitor.evaluate(point: inside, now: start)
        let timer = try XCTUnwrap(monitor.dwellTimer)
        monitor.evaluate(point: inside, now: start.addingTimeInterval(1))
        XCTAssertTrue(monitor.dwellTimer === timer)

        monitor.evaluate(point: outside, now: start.addingTimeInterval(2))
        XCTAssertFalse(timer.isValid)
        XCTAssertNil(monitor.dwellTimer)

        monitor.evaluate(point: inside)
        configuration.isEnabled = false
        monitor.configurationDidChange()
        XCTAssertNil(monitor.dwellTimer)

        configuration.isEnabled = true
        monitor.evaluate(point: inside)
        XCTAssertNotNil(monitor.dwellTimer)
        monitor.disarmUntilExit()
        XCTAssertNil(monitor.dwellTimer)
        monitor.evaluate(point: inside)
        XCTAssertNil(monitor.dwellTimer)
        monitor.evaluate(point: outside)
        monitor.evaluate(point: inside)
        XCTAssertNotNil(monitor.dwellTimer)
        monitor.stop()
        XCTAssertNil(monitor.dwellTimer)
        XCTAssertFalse(monitor.isRunning)
    }

    func testStationaryPointerTriggersOnceAndCanReenterDuringCooldown() async {
        var pointer = CGPoint(x: 50, y: 50)
        let first = expectation(description: "first dwell")
        let second = expectation(description: "dwell after cooldown")
        var count = 0
        let monitor = KikiTriggerCornerMonitor(
            configuration: KikiTriggerCornerConfiguration(dwellDuration: 0.015, cooldownDuration: 0.1),
            mouseLocationProvider: { pointer },
            screenFramesProvider: { [CGRect(x: 0, y: 0, width: 100, height: 100)] },
            onTrigger: {
                count += 1
                if count == 1 { first.fulfill() }
                if count == 2 { second.fulfill() }
            }
        )
        monitor.start()
        defer { monitor.stop() }
        pointer = CGPoint(x: 99, y: 99)
        monitor.evaluate()
        await fulfillment(of: [first], timeout: 2)
        XCTAssertNil(monitor.dwellTimer)
        monitor.evaluate()
        XCTAssertNil(monitor.dwellTimer)

        pointer = CGPoint(x: 50, y: 50)
        monitor.evaluate()
        pointer = CGPoint(x: 99, y: 99)
        monitor.evaluate()
        XCTAssertNotNil(monitor.dwellTimer)
        await fulfillment(of: [second], timeout: 2)
        XCTAssertEqual(count, 2)
        XCTAssertNil(monitor.dwellTimer)
    }

    func testModuleSuppliesFrenchWithoutHostStrings() {
        let key = "Top Right"
        XCTAssertEqual(Bundle.main.localizedString(forKey: key, value: "missing", table: nil), "missing")
        let module = Bundle.module
        let localizedModule = module.path(forResource: "fr", ofType: "lproj").flatMap(Bundle.init(path:))
        XCTAssertEqual(
            KikiLocalization.string(key, module: localizedModule ?? module, preferredLanguages: ["fr"]),
            "En haut à droite"
        )
    }

    func testHostOverridesOneKeyWhileOtherKeysUseModule() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let localization = root.appendingPathComponent("fr.lproj")
        try FileManager.default.createDirectory(at: localization, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try #""Top Right" = "Coin personnalisé";"#.write(
            to: localization.appendingPathComponent("Localizable.strings"),
            atomically: true,
            encoding: .utf8
        )

        let host = try XCTUnwrap(Bundle(url: localization))
        let module = Bundle.module
        let localizedModule = module.path(forResource: "fr", ofType: "lproj").flatMap(Bundle.init(path:))
        XCTAssertEqual(
            KikiLocalization.string("Top Right", module: localizedModule ?? module, host: host, preferredLanguages: ["fr"]),
            "Coin personnalisé"
        )
        XCTAssertEqual(
            KikiLocalization.string("Bottom Right", module: localizedModule ?? module, host: host, preferredLanguages: ["fr"]),
            "En bas à droite"
        )
    }

}

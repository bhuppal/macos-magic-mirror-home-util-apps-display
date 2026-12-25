import Foundation
import CoreFoundation
import IOKit
import Combine
import IOKit.pwr_mgt
import os

/// Owns only temporary power assertions. Never changes global energy or lock settings.
/// Display sleep affects every connected screen, so it is only requested during a
/// deliberately started full-screen session with the daily schedule enabled.
final class DisplayPower: ObservableObject {
    @Published private(set) var warning: String?
    private var systemAssertion: IOPMAssertionID?
    private var displayAssertion: IOPMAssertionID?
    private var activity: NSObjectProtocol?
    private var awake: Bool?
    private let logger = Logger(subsystem: "local.calendar-photo-display", category: "DailySchedule")

    private func assertion(_ type: String, reason: String) -> IOPMAssertionID? {
        var id: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), reason as CFString, &id)
        guard result == kIOReturnSuccess else {
            report("Could not acquire the Magic Mirror power assertion (\(result)).")
            return nil
        }
        return id
    }

    private func release(_ id: IOPMAssertionID?) {
        if let id { IOPMAssertionRelease(id) }
    }

    private func report(_ message: String) {
        warning = message
        logger.error("\(message, privacy: .public)")
    }

    private func request(_ path: String, _ arguments: [String], failure: String, expectedAwake: Bool) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { [weak self] process in
            guard process.terminationStatus != 0 else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.awake == expectedAwake else { return }
                self.report("\(failure) (exit \(process.terminationStatus)).")
            }
        }
        do { try process.run() }
        catch { report("\(failure): \(error.localizedDescription)") }
    }

    /// Called on the main actor. Only request a power change at a phase boundary.
    func apply(isAwake: Bool) {
        if activity == nil {
            warning = nil
            // Keep the small wall-clock scheduler responsive while the screen is off.
            activity = ProcessInfo.processInfo.beginActivity(
                options: .userInitiatedAllowingIdleSystemSleep,
                reason: "Magic Mirror daily display schedule")
            systemAssertion = assertion("PreventUserIdleSystemSleep", reason: "Magic Mirror daily wake timer")
        }
        guard awake != isAwake else { return }
        let wasSleeping = awake == false
        awake = isAwake
        if isAwake {
            displayAssertion = assertion("PreventUserIdleDisplaySleep", reason: "Magic Mirror display hours")
            // Holding an assertion alone will not wake a sleeping display.
            if wasSleeping {
                request("/usr/bin/caffeinate", ["-u", "-t", "5"],
                        failure: "Automatic screen wake failed", expectedAwake: true)
            }
        } else {
            release(displayAssertion)
            displayAssertion = nil
            // This is an immediate display sleep request, not system sleep or shutdown.
            request("/usr/bin/pmset", ["displaysleepnow"],
                    failure: "Automatic display sleep failed; the app will stay black", expectedAwake: false)
        }
    }

    /// Escape, exiting full screen, and app termination release all held resources.
    func stop() {
        release(displayAssertion)
        displayAssertion = nil
        release(systemAssertion)
        systemAssertion = nil
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
        awake = nil
    }

    deinit {
        release(displayAssertion)
        release(systemAssertion)
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
    }
}

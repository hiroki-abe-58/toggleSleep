import Foundation
import IOKit.ps

/// Why sleep prevention was turned off automatically, or was not turned on.
public enum AutoOffReason: Equatable, Sendable {
    case timerExpired
    case lowBattery(percent: Int, limit: Int)
    case overheating
}

/// What the safeguards look at.
public struct SystemConditions: Equatable, Sendable {
    /// Charge in percent while running on battery power. `nil` on AC power and on a Mac
    /// without a battery, where there is nothing to drain.
    public var batteryPercent: Int?
    public var isOverheating: Bool

    public init(batteryPercent: Int?, isOverheating: Bool) {
        self.batteryPercent = batteryPercent
        self.isOverheating = isOverheating
    }

    public static func current() -> SystemConditions {
        SystemConditions(
            batteryPercent: dischargingBatteryPercent(),
            // .serious: "performance is significantly impacted, the system needs to cool down".
            isOverheating: [.serious, .critical].contains(ProcessInfo.processInfo.thermalState)
        )
    }

    private static func dischargingBatteryPercent() -> Int? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }

        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(info, source)?
                    .takeUnretainedValue() as? [String: Any],
                  description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  description[kIOPSPowerSourceStateKey] as? String == kIOPSBatteryPowerValue,
                  let charge = description[kIOPSCurrentCapacityKey] as? Int,
                  let capacity = description[kIOPSMaxCapacityKey] as? Int, capacity > 0
            else { continue }
            return charge * 100 / capacity
        }
        return nil
    }
}

/// The user's limits. They exist for the Mac that ends up awake in a closed bag: a safety
/// net, not a security boundary.
public struct Safeguards: Equatable, Sendable {
    /// Turn off at or below this charge (percent) while on battery power. `nil`: never.
    public var batteryLimit: Int?
    public var turnsOffWhenOverheating: Bool

    public init(batteryLimit: Int?, turnsOffWhenOverheating: Bool) {
        self.batteryLimit = batteryLimit
        self.turnsOffWhenOverheating = turnsOffWhenOverheating
    }

    /// The reason sleep prevention must not stay on under `conditions`, if there is one.
    public func violation(in conditions: SystemConditions) -> AutoOffReason? {
        if turnsOffWhenOverheating, conditions.isOverheating {
            return .overheating
        }
        if let limit = batteryLimit, let percent = conditions.batteryPercent, percent <= limit {
            return .lowBattery(percent: percent, limit: limit)
        }
        return nil
    }
}

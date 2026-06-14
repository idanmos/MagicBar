import AppKit
import CoreGraphics

struct DisplayIdentity {
    let key: String
    let legacyKey: String
    let displayID: CGDirectDisplayID?

    static func resolve(for screen: NSScreen, displayIndex: Int) -> DisplayIdentity {
        let legacyKey = legacyDisplayKey(for: screen, displayIndex: displayIndex)

        guard
            let displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
            let uuid = CGDisplayCreateUUIDFromDisplayID(CGDirectDisplayID(displayID.uint32Value))?.takeRetainedValue()
        else {
            return DisplayIdentity(key: legacyKey, legacyKey: legacyKey, displayID: nil)
        }

        return DisplayIdentity(
            key: "display-\(CFUUIDCreateString(nil, uuid)! as String)",
            legacyKey: legacyKey,
            displayID: CGDirectDisplayID(displayID.uint32Value)
        )
    }

    private static func legacyDisplayKey(for screen: NSScreen, displayIndex: Int) -> String {
        guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            let frame = screen.frame
            return "\(displayIndex)-\(Int(frame.minX))-\(Int(frame.minY))-\(Int(frame.width))x\(Int(frame.height))"
        }

        return "screen-\(screenNumber.intValue)"
    }
}

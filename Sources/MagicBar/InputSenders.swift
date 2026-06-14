import AppKit
import CoreGraphics

enum MediaKey: Int32 {
    case soundUp = 0
    case soundDown = 1
    case brightnessUp = 2
    case brightnessDown = 3
    case play = 16
    case next = 17
    case previous = 18
}

enum MediaKeySender {
    static func send(keyType: Int32) {
        post(keyType: keyType, isDown: true)
        post(keyType: keyType, isDown: false)
    }

    private static func post(keyType: Int32, isDown: Bool) {
        let flags = isDown ? 0xA00 : 0xB00
        let data1 = (keyType << 16) | Int32(flags)

        let event = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flags)),
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int(data1),
            data2: -1
        )

        event?.cgEvent?.post(tap: .cghidEventTap)
    }
}

enum KeySender {
    static func send(keys: String, modifiers: CGEventFlags = []) {
        guard let scalar = keys.lowercased().unicodeScalars.first else { return }
        let keyCode = keyCode(for: Character(scalar)) ?? 0
        sendVirtualKey(keyCode, modifiers: modifiers)
    }

    static func sendVirtualKey(_ keyCode: CGKeyCode, modifiers: CGEventFlags = []) {
        guard
            let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
            let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false)
        else { return }

        down.flags = modifiers
        up.flags = modifiers
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private static func keyCode(for character: Character) -> CGKeyCode? {
        [
            "a": 0x00, "s": 0x01, "d": 0x02, "f": 0x03, "h": 0x04, "g": 0x05,
            "z": 0x06, "x": 0x07, "c": 0x08, "v": 0x09, "b": 0x0B, "q": 0x0C,
            "w": 0x0D, "e": 0x0E, "r": 0x0F, "y": 0x10, "t": 0x11, "1": 0x12,
            "2": 0x13, "3": 0x14, "4": 0x15, "6": 0x16, "5": 0x17, "=": 0x18,
            "9": 0x19, "7": 0x1A, "-": 0x1B, "8": 0x1C, "0": 0x1D, "]": 0x1E,
            "o": 0x1F, "u": 0x20, "[": 0x21, "i": 0x22, "p": 0x23, "l": 0x25,
            "j": 0x26, "'": 0x27, "k": 0x28, ";": 0x29, "\\": 0x2A, ",": 0x2B,
            "/": 0x2C, "n": 0x2D, "m": 0x2E, ".": 0x2F
        ][character]
    }
}

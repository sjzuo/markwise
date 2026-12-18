import Foundation

/// CRC-32/ISO-HDLC over the UTF-8 representation of a document.
public enum EditorContentIntegrity {
    public static func fullTextLength(_ text: String) -> Int {
        text.utf16.count
    }

    /// Returns exactly eight lowercase hexadecimal digits.
    public static func crc32Hex(_ text: String) -> String {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in text.utf8 {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                crc = (crc & 1) == 1
                    ? (crc >> 1) ^ 0xEDB8_8320
                    : crc >> 1
            }
        }
        crc ^= 0xFFFF_FFFF
        return String(format: "%08x", crc)
    }

    public static func isValidCRC32(_ value: String) -> Bool {
        value.range(of: "^[0-9a-f]{8}$", options: .regularExpression) != nil
    }
}

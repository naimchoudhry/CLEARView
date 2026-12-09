import Foundation

/// Evidence#7.2's reading of output, from Unicode's rule alone (the Standard's Table 3-7 of well-formed byte sequences, and the
/// "maximal subpart" substitution of its section 3.9): each maximal invalid sequence is one U+FFFD.
nonisolated enum Utf8Oracle {
    static func decode(_ bytes: [UInt8]) -> String {
        var out = String.UnicodeScalarView()
        var i = 0
        func within(_ k: Int, _ low: UInt8, _ high: UInt8) -> Bool { k < bytes.count && bytes[k] >= low && bytes[k] <= high }
        while i < bytes.count {
            let lead = bytes[i]
            if lead < 0x80 { out.append(Unicode.Scalar(lead)); i += 1; continue }
            var second: (UInt8, UInt8) = (0x80, 0xBF)
            let length: Int
            switch lead {
            case 0xC2...0xDF: length = 2
            case 0xE0: length = 3; second = (0xA0, 0xBF)
            case 0xE1...0xEC, 0xEE...0xEF: length = 3
            case 0xED: length = 3; second = (0x80, 0x9F)
            case 0xF0: length = 4; second = (0x90, 0xBF)
            case 0xF1...0xF3: length = 4
            case 0xF4: length = 4; second = (0x80, 0x8F)
            default: out.append("\u{FFFD}"); i += 1; continue
            }
            var taken = 1
            if within(i + 1, second.0, second.1) {
                taken = 2
                while taken < length && within(i + taken, 0x80, 0xBF) { taken += 1 }
            }
            if taken == length {
                var value = UInt32(lead) & (length == 2 ? 0x1F : length == 3 ? 0x0F : 0x07)
                for k in 1..<length { value = (value << 6) | (UInt32(bytes[i + k]) & 0x3F) }
                out.append(Unicode.Scalar(value) ?? "\u{FFFD}")
            } else {
                out.append("\u{FFFD}")
            }
            i += taken
        }
        return String(out)
    }
}

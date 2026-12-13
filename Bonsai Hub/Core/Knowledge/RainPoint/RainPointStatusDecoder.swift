//
//  RainPointStatusDecoder.swift
//  Bonsai World
//
//  HomGar getDeviceStatus values — legacy ASCII and 10#/11# TLV (TEM + RH).
//

import Foundation

enum RainPointStatusDecoder {
    static func metrics(value: String, model: String) -> (temperature: String?, humidity: String?, rain: String?) {
        let raw = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.count >= 3, raw[raw.startIndex].isNumber,
           raw[raw.index(raw.startIndex, offsetBy: 1)].isNumber,
           raw[raw.index(raw.startIndex, offsetBy: 2)] == "#" {
            return tlvMetrics(raw)
        }
        return asciiMetrics(raw)
    }

    // MARK: - TLV (10# / 11#)

    private static func tlvMetrics(_ raw: String) -> (temperature: String?, humidity: String?, rain: String?) {
        let z8 = raw.dropFirst().first == "1"
        guard let hash = raw.firstIndex(of: "#") else { return (nil, nil, nil) }
        var hex = String(raw[raw.index(after: hash)...]).uppercased()
        if let comma = hex.firstIndex(of: ",") {
            hex = String(hex[..<comma])
        }
        hex = hex.filter(\.isHexDigit)
        guard let bytes = hexBytes(hex), !bytes.isEmpty else { return (nil, nil, nil) }
        let entries = parseTLV(bytes, z8: z8)
        var temperature: String?
        var humidity: String?
        var rain: String?
        if let tem = first(named: "TEM", in: entries),
           tem.typeLen >= 2, tem.typeValue.count >= 3 {
            let rawF = signedLE16(tem.typeValue[1], tem.typeValue[2])
            temperature = celsiusText(fromTenthsFahrenheit: rawF)
        }
        if let rh = first(named: "RH", in: entries), rh.typeValue.count >= 2 {
            let value = Int(rh.typeValue[1])
            if value != 255, (0...100).contains(value) {
                humidity = "\(value) %"
            }
        }
        if let total = first(named: "TOTAL_RAIN", in: entries) ?? first(named: "DAY_RAIN", in: entries) {
            let tenths = leInt(total)
            if tenths >= 0, tenths < 1_000_000 {
                rain = rainText(fromTenths: tenths)
            }
        }
        return (temperature, humidity, rain)
    }

    private struct TLVEntry {
        var name: String
        var typeLen: Int
        var typeValue: [UInt8]
    }

    private static let typeNames: [Int: String] = [
        9: "TEM", 10: "RH", 13: "TOTAL_RAIN",
        31: "BAT", 32: "RSSI",
        43: "HOUR_RAIN", 44: "DAY_RAIN", 45: "WEEK_RAIN"
    ]

    private static func parseTLV(_ data: [UInt8], z8: Bool) -> [TLVEntry] {
        var entries: [TLVEntry] = []
        var i = 0
        let n = data.count
        while i < n {
            if z8 {
                i += 1
                if i >= n { break }
            }
            let h = Int(data[i])
            if (h >> 7) & 1 == 0 {
                let code = (h >> 4) & 7
                entries.append(
                    TLVEntry(
                        name: typeNames[code] ?? "UNKNOWN",
                        typeLen: 1,
                        typeValue: [data[i]]
                    )
                )
                i += 1
                continue
            }
            let i13 = (h >> 2) & 31
            let b10 = h & 3
            let typeLen = b10 + 1
            let copy = b10 + 2
            if i13 <= 30 {
                let code = i13 + 8
                let end = min(i + copy, n)
                entries.append(
                    TLVEntry(
                        name: typeNames[code] ?? "UNKNOWN",
                        typeLen: typeLen,
                        typeValue: Array(data[i..<end])
                    )
                )
                i += copy
            } else {
                i += 1
                if i >= n { break }
                let code = Int(data[i]) + 39
                let end = min(i + copy, n)
                entries.append(
                    TLVEntry(
                        name: typeNames[code] ?? "UNKNOWN",
                        typeLen: typeLen,
                        typeValue: Array(data[i..<end])
                    )
                )
                i += copy
            }
        }
        return entries
    }

    private static func first(named name: String, in entries: [TLVEntry]) -> TLVEntry? {
        entries.first { $0.name == name }
    }

    private static func signedLE16(_ lo: UInt8, _ hi: UInt8) -> Int {
        var raw = Int(lo) | (Int(hi) << 8)
        if raw > 32767 { raw -= 65536 }
        return raw
    }

    private static func leInt(_ entry: TLVEntry) -> Int {
        let payload = Array(entry.typeValue.dropFirst().prefix(entry.typeLen))
        var value = 0
        for (index, byte) in payload.enumerated() {
            value |= Int(byte) << (8 * index)
        }
        return value
    }

    private static func hexBytes(_ hex: String) -> [UInt8]? {
        guard hex.count >= 2, hex.count.isMultiple(of: 2) else { return nil }
        var bytes: [UInt8] = []
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else { return nil }
            bytes.append(byte)
            index = next
        }
        return bytes
    }

    // MARK: - Legacy ASCII

    private static func asciiMetrics(_ raw: String) -> (temperature: String?, humidity: String?, rain: String?) {
        let parts = raw.split(separator: ";", maxSplits: 1, omittingEmptySubsequences: false)
        let specific = parts.count > 1 ? String(parts[1]) : raw
        let trimmed = specific.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("|") else {
            return (nil, nil, nil)
        }
        if trimmed.uppercased().hasPrefix("R=") {
            return (nil, nil, rainText(from: String(trimmed.dropFirst(2))))
        }
        let fields = trimmed.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        guard fields.count < 8 else { return (nil, nil, nil) }

        var temperature: String?
        var humidity: String?
        var rain: String?

        if let namedTemp = namedValue("T", in: fields), let f10 = intHead(namedTemp) {
            temperature = celsiusText(fromTenthsFahrenheit: f10)
        } else if let first = fields.first, !first.uppercased().hasPrefix("R="),
                  let f10 = intHead(first) {
            temperature = celsiusText(fromTenthsFahrenheit: f10)
        }

        if let namedHum = namedValue("H", in: fields), let value = intHead(namedHum) {
            if value != 255, (0...100).contains(value) {
                humidity = "\(value) %"
            }
        } else if fields.count >= 2 {
            let second = fields[1].trimmingCharacters(in: .whitespaces)
            if !second.uppercased().hasPrefix("G="), let value = intHead(second) {
                if value != 255, (0...100).contains(value) {
                    humidity = "\(value) %"
                }
            }
        }

        if let namedRain = namedValue("R", in: fields) {
            rain = rainText(from: namedRain)
        } else if trimmed.uppercased().contains("R=") {
            for field in fields where field.uppercased().hasPrefix("R=") {
                rain = rainText(from: String(field.dropFirst(2)))
            }
        }
        return (temperature, humidity, rain)
    }

    private static func namedValue(_ key: String, in fields: [String]) -> String? {
        let prefix = "\(key)="
        for field in fields {
            let trimmed = field.trimmingCharacters(in: .whitespaces)
            if trimmed.uppercased().hasPrefix(prefix) {
                return String(trimmed.dropFirst(prefix.count))
            }
        }
        return nil
    }

    private static func rainText(from stats: String) -> String? {
        rainText(fromTenths: intHead(stats) ?? -1)
    }

    private static func rainText(fromTenths tenths: Int) -> String? {
        guard tenths >= 0 else { return nil }
        let mm = Double(tenths) / 10
        if mm == mm.rounded() {
            return "\(Int(mm)) mm"
        }
        return String(format: "%.1f mm", mm)
    }

    private static func celsiusText(fromTenthsFahrenheit f10: Int) -> String? {
        if f10 == 32767 || f10 == -32768 || f10 == 32766 || f10 == 50000 { return nil }
        let celsius = ((Double(f10) / 10 - 32) * 5 / 9)
        return String(format: "%.1f°", celsius)
    }

    private static func intHead(_ raw: String) -> Int? {
        let head = raw.split(separator: "(", maxSplits: 1, omittingEmptySubsequences: true)
            .first.map(String.init) ?? raw
        let trimmed = head.trimmingCharacters(in: .whitespaces)
        if let value = Int(trimmed) { return value }
        let digits = trimmed.filter { $0.isNumber || $0 == "-" }
        return Int(digits)
    }
}

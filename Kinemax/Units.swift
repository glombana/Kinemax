//
//  Units.swift
//  Kinemax
//
//  Reads what you typed ("32 fps", "9.8 m/s^2", "20 m") and turns it into
//  a plain number in metric units (m, m/s, m/s^2, s), which is what the
//  solver uses. Also formats answers in both metric and feet.
//

import Foundation

enum Units {

    /// 1 foot is exactly 0.3048 meters.
    static let metersPerFoot = 0.3048

    /// Every unit spelling we accept, after cleanup (lowercase, no spaces,
    /// "²" and "^2" turned into "2", "/sec" turned into "/s"),
    /// mapped to "multiply by this to get metric".
    static let accepted: [Variable: [String: Double]] = {
        let velocity: [String: Double] = [
            "m/s": 1, "mps": 1,
            "ft/s": Units.metersPerFoot, "f/s": Units.metersPerFoot, "fps": Units.metersPerFoot,
            "feet/s": Units.metersPerFoot,
        ]
        let acceleration: [String: Double] = [
            "m/s2": 1, "mps2": 1, "m/s/s": 1,
            "ft/s2": Units.metersPerFoot, "f/s2": Units.metersPerFoot, "fps2": Units.metersPerFoot,
            "ft/s/s": Units.metersPerFoot, "fps/s": Units.metersPerFoot, "feet/s2": Units.metersPerFoot,
        ]
        let displacement: [String: Double] = [
            "m": 1, "meter": 1, "meters": 1, "metre": 1, "metres": 1,
            "ft": Units.metersPerFoot, "f": Units.metersPerFoot, "foot": Units.metersPerFoot, "feet": Units.metersPerFoot,
        ]
        let time: [String: Double] = ["s": 1, "sec": 1, "secs": 1, "second": 1, "seconds": 1]
        return [.vi: velocity, .vf: velocity, .a: acceleration, .t: time, .dx: displacement]
    }()

    /// Lowercase, drop spaces, and make "²", "^2", and "/sec" uniform.
    static func normalize(_ unit: String) -> String {
        unit.lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "²", with: "2")
            .replacingOccurrences(of: "^2", with: "2")
            .replacingOccurrences(of: "/sec", with: "/s")
    }

    /// Turn one box's text into a metric number.
    /// Returns nil for a blank box (that variable is an unknown).
    static func parse(_ text: String, for variable: Variable) throws -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")   // accept "1,5" as 1.5
        if cleaned.isEmpty { return nil }

        // Split "32.5 fps" into "32.5" and "fps": the number is the leading
        // run of digits, ".", "-", and "+"; everything after it is the unit.
        let numberChars = Set("0123456789.-+")
        let numberPart = String(cleaned.prefix { numberChars.contains($0) })
        let unitPart = String(cleaned.dropFirst(numberPart.count))

        guard let number = Double(numberPart) else {
            throw UnitError.notANumber(variable, text)
        }
        let unit = normalize(unitPart)
        if unit.isEmpty {
            // Time only comes in seconds, so a bare number is unambiguous.
            if variable == .t { return number }
            throw UnitError.missingUnit(variable)
        }
        guard let factor = accepted[variable]?[unit] else {
            throw UnitError.unknownUnit(variable, unitPart.trimmingCharacters(in: .whitespaces))
        }
        return number * factor
    }

    /// Format an answer in metric, plus feet where it applies.
    /// e.g. "Vf = 19.6 m/s (64.3 ft/s)" or "t = 2 s".
    static func describe(_ variable: Variable, _ metricValue: Double) -> String {
        let x = abs(metricValue) < KinematicsSolver.epsilon ? 0 : metricValue // avoid "-0"
        let feet = x / metersPerFoot
        switch variable {
        case .vi, .vf: return "\(variable.symbol) = \(format(x)) m/s (\(format(feet)) ft/s)"
        case .a:       return "\(variable.symbol) = \(format(x)) m/s² (\(format(feet)) ft/s²)"
        case .dx:      return "\(variable.symbol) = \(format(x)) m (\(format(feet)) ft)"
        case .t:       return "\(variable.symbol) = \(format(x)) s"
        }
    }

    /// Up to 4 decimals, no trailing zeros (2.5 not 2.5000).
    static func format(_ x: Double) -> String {
        x.formatted(.number.precision(.fractionLength(0...4)))
    }
}

enum UnitError: Error, Equatable {
    case notANumber(Variable, String)
    case missingUnit(Variable)
    case unknownUnit(Variable, String)

    var message: String {
        switch self {
        case .notANumber(let v, let text):
            return "\(v.label): \"\(text)\" doesn't start with a number."
        case .missingUnit(let v):
            return "\(v.label): add a unit, \(v.placeholder)."
        case .unknownUnit(let v, let unit):
            return "\(v.label): \"\(unit)\" isn't a unit I know. Try \(v.placeholder.dropFirst(5))."
        }
    }
}

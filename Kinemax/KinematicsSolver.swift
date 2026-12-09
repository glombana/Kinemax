//
//  KinematicsSolver.swift
//  Kinemax
//
//  The "brain" of the app. It knows nothing about buttons or text boxes.
//  You hand it any 3 of the 5 SUVAT values and it hands back the other 2.
//
//  The five variables:
//      vi = initial velocity (m/s)
//      vf = final velocity   (m/s)
//      a  = acceleration     (m/s^2)
//      t  = time             (s)
//      dx = displacement     (m)
//
//  The five equations (each one leaves out exactly one variable):
//      1. vf = vi + a*t              (no dx)
//      2. dx = vi*t + 1/2*a*t^2      (no vf)
//      3. dx = vf*t - 1/2*a*t^2      (no vi)
//      4. vf^2 = vi^2 + 2*a*dx       (no t)
//      5. dx = 1/2*(vi + vf)*t       (no a)
//

import Foundation

/// The five SUVAT variables. `CaseIterable` lets us loop over all of them.
enum Variable: String, CaseIterable {
    case vi, vf, a, t, dx

    /// The text shown above each box on screen.
    var label: String {
        switch self {
        case .vi: return "Initial velocity, Vi"
        case .vf: return "Final velocity, Vf"
        case .a:  return "Acceleration, a"
        case .t:  return "Time, t"
        case .dx: return "Displacement, Δx"
        }
    }

    /// Short name used in answers, e.g. "Vf = 19.6 m/s".
    var symbol: String {
        switch self {
        case .vi: return "Vi"
        case .vf: return "Vf"
        case .a:  return "a"
        case .t:  return "t"
        case .dx: return "Δx"
        }
    }

    /// Grey hint text inside an empty box, showing what units it accepts.
    var placeholder: String {
        switch self {
        case .vi, .vf: return "e.g. 0 m/s or 0 fps"
        case .a:       return "e.g. 9.8 m/s^2 or 32.2 ft/s^2"
        case .t:       return "e.g. 2 or 2 s"
        case .dx:      return "e.g. 20 m or 65 ft"
        }
    }
}

/// One complete answer: a value for every variable.
/// Some problems have two valid answers (a quadratic or a ± square root),
/// so the solver returns a list of these.
struct Solution: Equatable {
    var vi: Double
    var vf: Double
    var a: Double
    var t: Double
    var dx: Double

    func value(of v: Variable) -> Double {
        switch v {
        case .vi: return vi
        case .vf: return vf
        case .a:  return a
        case .t:  return t
        case .dx: return dx
        }
    }
}

/// Everything that can go wrong, each with a plain-English message.
enum SolverError: Error, Equatable {
    case needExactlyThreeKnowns(given: Int)
    case noRealSolution(String)
    case infinitelyManySolutions(String)

    var message: String {
        switch self {
        case .needExactlyThreeKnowns(let given):
            return "Enter exactly 3 known values (you entered \(given))."
        case .noRealSolution(let why):
            return "No physical solution: \(why)"
        case .infinitelyManySolutions(let why):
            return "Not enough information: \(why)"
        }
    }
}

enum KinematicsSolver {

    /// Treat numbers this close to zero as zero, so floating-point
    /// round-off (like 0.1 + 0.2 - 0.3 = 0.00000000000000004) doesn't fool us.
    static let epsilon = 1e-9

    static func isZero(_ x: Double) -> Bool { abs(x) < epsilon }

    /// Solve a*x^2 + b*x + c = 0 and return the real roots.
    /// If a is zero it's really a straight line (b*x + c = 0), so handle that too.
    static func realRoots(a: Double, b: Double, c: Double) -> [Double] {
        if isZero(a) {
            if isZero(b) { return [] }          // no x at all; caller decides what that means
            return [-c / b]
        }
        let discriminant = b * b - 4 * a * c
        if discriminant < -epsilon { return [] } // negative under the square root: no real roots
        if isZero(discriminant) { return [-b / (2 * a)] }
        let root = discriminant.squareRoot()
        return [(-b + root) / (2 * a), (-b - root) / (2 * a)]
    }

    /// The main entry point. `known` holds exactly three variables and their values.
    static func solve(_ known: [Variable: Double]) throws -> [Solution] {
        guard known.count == 3 else {
            throw SolverError.needExactlyThreeKnowns(given: known.count)
        }

        // Pull each value out; the two we don't know will be nil.
        let vi = known[.vi], vf = known[.vf], a = known[.a], t = known[.t], dx = known[.dx]

        // Time can't be negative, and we can't have a negative time sneak in from a ± root.
        if let t, t < -epsilon {
            throw SolverError.noRealSolution("time can't be negative.")
        }

        var answers: [Solution] = []

        // There are 10 ways to pick which 2 variables are unknown.
        // Each `case` below handles one of them.
        switch (vi, vf, a, t, dx) {

        // Unknown: vf, dx.  Known: vi, a, t.
        case let (vi?, nil, a?, t?, nil):
            answers = [Solution(vi: vi, vf: vi + a * t, a: a, t: t,
                                dx: vi * t + 0.5 * a * t * t)]   // eq 1, eq 2

        // Unknown: vf, t.  Known: vi, a, dx.  QUADRATIC in t (eq 2):
        //   1/2*a*t^2 + vi*t - dx = 0
        case let (vi?, nil, a?, nil, dx?):
            let roots = realRoots(a: 0.5 * a, b: vi, c: -dx)
            if roots.isEmpty {
                if isZero(a) && isZero(vi) {
                    if isZero(dx) {
                        throw SolverError.infinitelyManySolutions("the object never moves, so any time works.")
                    }
                    throw SolverError.noRealSolution("an object at rest with no acceleration can't move.")
                }
                throw SolverError.noRealSolution("the object never reaches that displacement.")
            }
            for time in roots where time >= -epsilon {
                answers.append(Solution(vi: vi, vf: vi + a * time, a: a, t: max(time, 0), dx: dx)) // eq 1
            }

        // Unknown: vf, a.  Known: vi, t, dx.
        case let (vi?, nil, nil, t?, dx?):
            guard !isZero(t) else {
                throw SolverError.noRealSolution("can't find acceleration when time is 0.")
            }
            let vf = 2 * dx / t - vi                     // eq 5
            answers = [Solution(vi: vi, vf: vf, a: (vf - vi) / t, t: t, dx: dx)] // eq 1

        // Unknown: vi, dx.  Known: vf, a, t.
        case let (nil, vf?, a?, t?, nil):
            answers = [Solution(vi: vf - a * t, vf: vf, a: a, t: t,
                                dx: vf * t - 0.5 * a * t * t)]   // eq 1, eq 3

        // Unknown: vi, t.  Known: vf, a, dx.  QUADRATIC in t (eq 3):
        //   1/2*a*t^2 - vf*t + dx = 0
        case let (nil, vf?, a?, nil, dx?):
            let roots = realRoots(a: 0.5 * a, b: -vf, c: dx)
            if roots.isEmpty {
                if isZero(a) && isZero(vf) {
                    if isZero(dx) {
                        throw SolverError.infinitelyManySolutions("the object never moves, so any time works.")
                    }
                    throw SolverError.noRealSolution("an object at rest with no acceleration can't move.")
                }
                throw SolverError.noRealSolution("no starting velocity gives that result.")
            }
            for time in roots where time >= -epsilon {
                answers.append(Solution(vi: vf - a * time, vf: vf, a: a, t: max(time, 0), dx: dx)) // eq 1
            }

        // Unknown: vi, a.  Known: vf, t, dx.
        case let (nil, vf?, nil, t?, dx?):
            guard !isZero(t) else {
                throw SolverError.noRealSolution("can't find acceleration when time is 0.")
            }
            let vi = 2 * dx / t - vf                     // eq 5
            answers = [Solution(vi: vi, vf: vf, a: (vf - vi) / t, t: t, dx: dx)] // eq 1

        // Unknown: a, dx.  Known: vi, vf, t.
        case let (vi?, vf?, nil, t?, nil):
            guard !isZero(t) else {
                throw SolverError.noRealSolution("can't find acceleration when time is 0.")
            }
            answers = [Solution(vi: vi, vf: vf, a: (vf - vi) / t, t: t,
                                dx: 0.5 * (vi + vf) * t)]        // eq 1, eq 5

        // Unknown: a, t.  Known: vi, vf, dx.
        case let (vi?, vf?, nil, nil, dx?):
            let sum = vi + vf
            if isZero(sum) {                              // eq 5 would divide by zero
                if isZero(dx) && isZero(vi) {
                    throw SolverError.infinitelyManySolutions("the object is at rest, so any time works.")
                }
                throw SolverError.noRealSolution("Vi + Vf = 0, so eq 5 can't be solved for time.")
            }
            let time = 2 * dx / sum                       // eq 5
            if time < -epsilon {
                throw SolverError.noRealSolution("that would take negative time.")
            }
            if isZero(time) {
                guard isZero(vf - vi) else {
                    throw SolverError.noRealSolution("velocity can't change in zero time.")
                }
                throw SolverError.infinitelyManySolutions("no displacement and no time, so acceleration can be anything.")
            }
            answers = [Solution(vi: vi, vf: vf, a: (vf - vi) / time, t: time, dx: dx)] // eq 1

        // Unknown: t, dx.  Known: vi, vf, a.
        case let (vi?, vf?, a?, nil, nil):
            if isZero(a) {                                // eq 1 would divide by zero
                if isZero(vf - vi) {
                    throw SolverError.infinitelyManySolutions("with no acceleration and no velocity change, any time works.")
                }
                throw SolverError.noRealSolution("velocity can't change with zero acceleration.")
            }
            let time = (vf - vi) / a                      // eq 1
            if time < -epsilon {
                throw SolverError.noRealSolution("that would take negative time.")
            }
            answers = [Solution(vi: vi, vf: vf, a: a, t: max(time, 0),
                                dx: (vf * vf - vi * vi) / (2 * a))] // eq 4

        // Unknown: vi, vf.  Known: a, t, dx.
        case let (nil, nil, a?, t?, dx?):
            guard !isZero(t) else {
                throw SolverError.noRealSolution("can't find velocities when time is 0.")
            }
            let vi = dx / t - 0.5 * a * t                 // eq 2 rearranged
            answers = [Solution(vi: vi, vf: vi + a * t, a: a, t: t, dx: dx)] // eq 1

        default:
            // Unreachable: exactly 3 known always matches one of the 10 cases above.
            throw SolverError.needExactlyThreeKnowns(given: known.count)
        }

        if answers.isEmpty {
            throw SolverError.noRealSolution("every answer needs negative time.")
        }
        return answers
    }
}

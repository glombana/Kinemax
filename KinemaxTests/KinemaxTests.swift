//
//  KinemaxTests.swift
//  KinemaxTests
//
//  Created by Greg Lombana on 5/7/25.
//
//  Each test gives the solver 3 values from a problem whose answer we
//  already know and checks it gets the other 2 right. Run them in Xcode
//  with Cmd-U. A green diamond next to each test means it passed.
//
//  Reference problem used by most tests (all consistent with each other):
//      vi = 2, vf = 10, a = 4, t = 2, dx = 12
//

import Testing
@testable import Kinemax

/// "Close enough" check for decimals.
func near(_ x: Double, _ y: Double) -> Bool { abs(x - y) < 1e-5 }

let reference = Solution(vi: 2, vf: 10, a: 4, t: 2, dx: 12)

/// Give the solver 3 values from the reference problem and check all 5 come back right.
func checkReference(knowing vars: [Variable]) throws {
    var known: [Variable: Double] = [:]
    for v in vars { known[v] = reference.value(of: v) }
    let answers = try KinematicsSolver.solve(known)
    let match = answers.contains { s in
        Variable.allCases.allSatisfy { near(s.value(of: $0), reference.value(of: $0)) }
    }
    #expect(match, "Knowing \(vars), got \(answers)")
}

struct KinemaxTests {

    // All 10 ways of choosing 3 knowns out of 5.
    @Test func knowViAT()   throws { try checkReference(knowing: [.vi, .a, .t]) }
    @Test func knowViADx()  throws { try checkReference(knowing: [.vi, .a, .dx]) }
    @Test func knowViTDx()  throws { try checkReference(knowing: [.vi, .t, .dx]) }
    @Test func knowVfAT()   throws { try checkReference(knowing: [.vf, .a, .t]) }
    @Test func knowVfADx()  throws { try checkReference(knowing: [.vf, .a, .dx]) }
    @Test func knowVfTDx()  throws { try checkReference(knowing: [.vf, .t, .dx]) }
    @Test func knowViVfT()  throws { try checkReference(knowing: [.vi, .vf, .t]) }
    @Test func knowViVfDx() throws { try checkReference(knowing: [.vi, .vf, .dx]) }
    @Test func knowViVfA()  throws { try checkReference(knowing: [.vi, .vf, .a]) }
    @Test func knowATDx()   throws { try checkReference(knowing: [.a, .t, .dx]) }

    // Ball thrown up at 20 m/s, gravity -9.8. When is it 15 m above the launch point?
    // Two real answers: on the way up and on the way down.
    @Test func quadraticGivesTwoTimes() throws {
        let answers = try KinematicsSolver.solve([.vi: 20, .a: -9.8, .dx: 15])
        #expect(answers.count == 2)
        let times = answers.map(\.t).sorted()
        #expect(near(times[0], 0.990242), "got \(times)")  // (20 - sqrt(106)) / 9.8
        #expect(near(times[1], 3.091391), "got \(times)")  // (20 + sqrt(106)) / 9.8
    }

    // Same ball can never get 30 m up (max height is about 20.4 m).
    @Test func quadraticWithNoRealRoots() {
        #expect(throws: SolverError.self) {
            try KinematicsSolver.solve([.vi: 20, .a: -9.8, .dx: 30])
        }
    }

    // a = 0 turns the quadratic into a straight line: t = dx / vi.
    @Test func zeroAccelerationIsLinear() throws {
        let answers = try KinematicsSolver.solve([.vi: 5, .a: 0, .dx: 20])
        #expect(answers.count == 1)
        #expect(near(answers[0].t, 4))
        #expect(near(answers[0].vf, 5))
    }

    @Test func divideByZeroTimeIsCaught() {
        #expect(throws: SolverError.self) {
            try KinematicsSolver.solve([.vi: 2, .vf: 10, .t: 0])
        }
    }

    @Test func divideByZeroAccelerationIsCaught() {
        #expect(throws: SolverError.self) {
            try KinematicsSolver.solve([.vi: 2, .vf: 10, .a: 0])
        }
    }

    @Test func negativeTimeIsRejected() {
        #expect(throws: SolverError.self) {
            try KinematicsSolver.solve([.vi: 2, .a: 4, .t: -1])
        }
    }

    @Test func wrongNumberOfKnowns() {
        #expect(throws: SolverError.needExactlyThreeKnowns(given: 2)) {
            try KinematicsSolver.solve([.vi: 2, .a: 4])
        }
        #expect(throws: SolverError.needExactlyThreeKnowns(given: 4)) {
            try KinematicsSolver.solve([.vi: 2, .a: 4, .t: 2, .dx: 12])
        }
    }
}

// Units: reading what you type and converting feet to meters.
struct UnitTests {

    @Test func metricPassesThrough() throws {
        #expect(try Units.parse("9.8 m/s^2", for: .a) == 9.8)
        #expect(try Units.parse("9.8m/s²", for: .a) == 9.8)
        #expect(try Units.parse("20 m", for: .dx) == 20)
        #expect(try Units.parse("2 s", for: .t) == 2)
        #expect(try Units.parse("0 m/s", for: .vi) == 0)
    }

    @Test func feetConvertToMeters() throws {
        for text in ["10 fps", "10 f/s", "10 ft/s", "10 FPS", "10 ft/sec"] {
            #expect(near(try Units.parse(text, for: .vf)!, 3.048), "\(text)")
        }
        #expect(near(try Units.parse("32.174 ft/s^2", for: .a)!, 9.80664))
        #expect(near(try Units.parse("100 ft", for: .dx)!, 30.48))
    }

    @Test func blankMeansUnknown() throws {
        #expect(try Units.parse("   ", for: .t) == nil)
    }

    @Test func unitIsRequired() {
        #expect(throws: UnitError.missingUnit(.vi)) {
            try Units.parse("5", for: .vi)
        }
    }

    @Test func timeDefaultsToSeconds() throws {
        #expect(try Units.parse("2", for: .t) == 2)
        #expect(try Units.parse("2 s", for: .t) == 2)
    }

    @Test func wrongKindOfUnitIsRejected() {
        #expect(throws: UnitError.unknownUnit(.dx, "m/s")) {
            try Units.parse("5 m/s", for: .dx)
        }
    }

    @Test func notANumberIsRejected() {
        #expect(throws: UnitError.notANumber(.t, "abc")) {
            try Units.parse("abc", for: .t)
        }
    }

    @Test func answersShowMetersAndFeet() {
        #expect(Units.describe(.vf, 3.048) == "Vf = 3.048 m/s (10 ft/s)")
        #expect(Units.describe(.dx, 30.48) == "Δx = 30.48 m (100 ft)")
        #expect(Units.describe(.t, 2) == "t = 2 s")
    }

    // Default dropped ball, 20 m building: lands after 2.0203 s at 19.799 m/s.
    @Test func droppedBallFromBuilding() throws {
        let known: [Variable: Double] = [
            .vi: try Units.parse("0 m/s", for: .vi)!,
            .a: try Units.parse("9.8 m/s^2", for: .a)!,
            .dx: try Units.parse("65.6168 ft", for: .dx)!,   // = 20 m
        ]
        let answers = try KinematicsSolver.solve(known)
        #expect(answers.count == 1)
        #expect(near(answers[0].t, 2.020305))
        #expect(near(answers[0].vf, 19.79899))
    }
}

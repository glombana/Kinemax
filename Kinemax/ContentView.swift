//
//  ContentView.swift
//  Kinemax
//
//  Created by Greg Lombana on 5/7/25.
//
//  The screen. It only collects what you type, hands it to Units (to read
//  the units) and KinematicsSolver (to do the physics), and shows the answer.
//

import SwiftUI

struct ContentView: View {
    /// Starting values: a ball dropped from rest, falling under gravity.
    static let defaults: [Variable: String] = [.vi: "0 m/s", .a: "9.8 m/s^2"]

    // One text box per variable. `@State` tells SwiftUI to redraw the
    // screen whenever any of these change.
    @State private var inputs: [Variable: String] = ContentView.defaults
    @State private var resultLines: [String] = []
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(Variable.allCases, id: \.self) { variable in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(variable.label).font(.subheadline)
                            TextField(variable.placeholder, text: binding(for: variable))
                                .keyboardType(.numbersAndPunctuation) // digits, ".", "-", "/"
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                    }
                } header: {
                    Text("Fill in any 3 with units, leave 2 blank")
                } footer: {
                    Text("Down is positive. Units: m/s or ft/s (fps, f/s), m/s^2 or ft/s^2, m or ft, s (optional for time).")
                }

                Section {
                    Button("Solve", action: solve)
                    Button("Reset to dropped ball", role: .destructive, action: reset)
                }

                if let errorMessage {
                    Section("Problem") {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }

                ForEach(Array(resultLines.enumerated()), id: \.offset) { index, line in
                    Section(resultLines.count > 1 ? "Answer \(index + 1)" : "Answer") {
                        Text(line).font(.body.monospacedDigit())
                    }
                }
            }
            .navigationTitle("Kinemax")
        }
    }

    /// Connects one text box to its slot in the `inputs` dictionary.
    private func binding(for variable: Variable) -> Binding<String> {
        Binding(
            get: { inputs[variable, default: ""] },
            set: { inputs[variable] = $0 }
        )
    }

    private func solve() {
        resultLines = []
        errorMessage = nil

        do {
            // 1. Read each box. Blank boxes are the unknowns; the rest become
            //    metric numbers (feet are converted to meters here).
            var known: [Variable: Double] = [:]
            for variable in Variable.allCases {
                if let value = try Units.parse(inputs[variable, default: ""], for: variable) {
                    known[variable] = value
                }
            }

            // 2. Ask the solver.
            let solutions = try KinematicsSolver.solve(known)
            let unknowns = Variable.allCases.filter { known[$0] == nil }

            // 3. Show the two values you didn't enter, in metric and feet.
            resultLines = solutions.map { solution in
                unknowns
                    .map { Units.describe($0, solution.value(of: $0)) }
                    .joined(separator: "\n")
            }
        } catch let error as UnitError {
            errorMessage = error.message
        } catch let error as SolverError {
            errorMessage = error.message
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func reset() {
        inputs = ContentView.defaults
        resultLines = []
        errorMessage = nil
    }
}

#Preview {
    ContentView()
}

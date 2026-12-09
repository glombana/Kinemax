//
//  ContentView.swift
//  Kinemax
//
//  Created by Greg Lombana on 5/7/25.
//
//  The screen. It only collects what you type, hands it to
//  KinematicsSolver, and shows what comes back. No physics lives here.
//

import SwiftUI

struct ContentView: View {
    // One text box per variable. `@State` tells SwiftUI to redraw the
    // screen whenever any of these change.
    @State private var inputs: [Variable: String] = [:]
    @State private var resultLines: [String] = []
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(Variable.allCases, id: \.self) { variable in
                        TextField(variable.label, text: binding(for: variable))
                            .keyboardType(.numbersAndPunctuation) // has digits, ".", and "-"
                    }
                } header: {
                    Text("Fill in any 3, leave 2 blank")
                }

                Section {
                    Button("Solve", action: solve)
                    Button("Clear", role: .destructive, action: clear)
                }

                if let errorMessage {
                    Section("Problem") {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }

                ForEach(Array(resultLines.enumerated()), id: \.offset) { index, line in
                    Section(resultLines.count > 1 ? "Answer \(index + 1)" : "Answer") {
                        Text(line).font(.title3.monospacedDigit())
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

        // 1. Turn the typed text into numbers. Blank boxes are the unknowns.
        var known: [Variable: Double] = [:]
        for variable in Variable.allCases {
            let text = inputs[variable, default: ""]
                .trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: ",", with: ".") // accept "1,5" as 1.5
            if text.isEmpty { continue }
            guard let number = Double(text) else {
                errorMessage = "\"\(text)\" in \(variable.label) isn't a number."
                return
            }
            known[variable] = number
        }

        // 2. Ask the solver. `try` means it might throw one of our SolverErrors.
        do {
            let solutions = try KinematicsSolver.solve(known)
            let unknowns = Variable.allCases.filter { known[$0] == nil }

            // 3. Show only the two values the user didn't enter.
            resultLines = solutions.map { solution in
                unknowns
                    .map { "\($0.rawValue) = \(format(solution.value(of: $0)))" }
                    .joined(separator: "\n")
            }
        } catch let error as SolverError {
            errorMessage = error.message
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func clear() {
        inputs = [:]
        resultLines = []
        errorMessage = nil
    }

    /// Up to 4 decimals, no trailing zeros (2.5 not 2.5000).
    private func format(_ x: Double) -> String {
        let cleaned = abs(x) < KinematicsSolver.epsilon ? 0 : x // avoid showing "-0"
        return cleaned.formatted(.number.precision(.fractionLength(0...4)))
    }
}

#Preview {
    ContentView()
}

//
//  ContentView.swift
//  Kinemax
//
//  Created by Greg Lombana on 5/7/25.
//

import SwiftUI

struct ContentView: View {
    @State private var Vi: String = ""
    @State private var Vf: String = ""
    @State private var dV: String = ""
    @State private var Xi: String = ""
    @State private var Xf: String = ""
    @State private var dX: String = ""
    @State private var A: String = ""
    @State private var T: String = ""
    
    @State private var solveFor: String = ""
    @State private var result: String = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Enter known values (meters and seconds)")
                    .font(.headline)
                Text("Enter '!' for the variable to solve for")
                    .font(.subheadline)

                Group {
                    inputField(label: "Initial Velocity (Vi)", text: $Vi)
                    inputField(label: "Final Velocity (Vf)", text: $Vf)
                    inputField(label: "Change in Velocity (dV)", text: $dV)
                    inputField(label: "Initial Position (Xi)", text: $Xi)
                    inputField(label: "Final Position (Xf)", text: $Xf)
                    inputField(label: "Change in Position (dX)", text: $dX)
                    inputField(label: "Acceleration (A)", text: $A)
                    inputField(label: "Time (T)", text: $T)
                }

                Button("Solve") {
                    solve()
                }
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)

                Text(result)
                    .font(.title2)
                    .foregroundColor(.green)
            }
            .padding()
        }
    }

    func inputField(label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading) {
            Text(label).font(.subheadline)
            TextField(label, text: text)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }

    func solve() {
        let vars: [String: String] = ["Vi": Vi, "Vf": Vf, "dV": dV, "Xi": Xi, "Xf": Xf, "dX": dX, "A": A, "T": T]

        guard let target = vars.first(where: { $0.value == "!" })?.key else {
            result = "Please mark one variable with '!' to solve for."
            return
        }
        solveFor = target

        // Convert knowns to Doubles where possible
        let v = vars.mapValues { Double($0) ?? nil }
        var solutions: [Double] = []

        // Example: solve for Vf
        if solveFor == "Vf", let Vi = v["Vi"]!, let A = v["A"]!, let T = v["T"]! {
            solutions.append(Vi + A * T)
        }

        if !solutions.isEmpty {
            let formatted = solutions.map { String(format: "%.2f", $0) }.joined(separator: ", ")
            result = "\(solveFor) = \(formatted)"
        } else {
            result = "No valid solution found."
        }
    }
}

#Preview {
    ContentView()
}

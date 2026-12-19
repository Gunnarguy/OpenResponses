//
//  ModelSwitchSheet.swift
//  OpenResponses
//
//  The Mac's form of the Ask Before Switching Models prompt. iPhone and iPad use an alert with the same title,
//  message and choices; on the Mac that alert drew three of its four buttons and left out Cancel.
//

#if os(macOS)
import SwiftUI

struct ModelSwitchSheet: View {
    let request: ModelSwitchRequest
    let choose: (ModelSwitchChoice) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(request.title)
                .font(.headline)
            Text(request.message)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 8) {
                ForEach(Array(request.choices.enumerated()), id: \.offset) { index, choice in
                    button(for: choice, isFirst: index == 0)
                }
            }
            .padding(.top, 4)
        }
        .padding(20)
        .frame(width: 400)
    }

    @ViewBuilder
    private func button(for choice: ModelSwitchChoice, isFirst: Bool) -> some View {
        let label = Text(request.label(for: choice)).frame(maxWidth: .infinity)
        if choice == .cancel {
            Button { choose(choice) } label: { label }
                .keyboardShortcut(.cancelAction)
                .controlSize(.large)
        } else if isFirst {
            Button { choose(choice) } label: { label }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .controlSize(.large)
        } else {
            Button { choose(choice) } label: { label }
                .controlSize(.large)
        }
    }
}
#endif

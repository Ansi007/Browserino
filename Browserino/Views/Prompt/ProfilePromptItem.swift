//
//  ProfilePromptItem.swift
//  Browserino
//
//  Selector row for a Chromium profile (indented under browser context).
//

import SwiftUI

struct ProfilePromptItem: View {
    var profile: BrowserProfile
    var browserDisplayName: String
    var bundle: Bundle
    var shortcut: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center) {
                Text("\(browserDisplayName) — \(profile.profileDisplayName)")
                    .font(.system(size: 12, weight: .bold))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                Spacer()

                if let shortcut {
                    Text(shortcut)
                        .font(.caption)
                        .frame(minWidth: 4)
                        .opacity(0.5)
                        .padding(5)
                        .background(Color.secondary.opacity(0.2))
                        .cornerRadius(4)
                }

                Spacer()
                    .frame(width: 8)

                Image(nsImage: NSWorkspace.shared.icon(forFile: bundle.bundlePath))
                    .resizable()
                    .frame(width: 24, height: 24)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 8)
            .padding(.leading, 10)
        }
        .if(shortcut != nil) {
            $0.keyboardShortcut(
                KeyEquivalent(shortcut!.lowercased().first!),
                modifiers: [.shift]
            ).background {
                Button(action: action) {}
                    .opacity(0)
                    .keyboardShortcut(
                        KeyEquivalent(shortcut!.lowercased().first!),
                        modifiers: []
                    )
            }
        }
    }
}

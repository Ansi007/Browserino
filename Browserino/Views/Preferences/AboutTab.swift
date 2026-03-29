//
//  AboutTab.swift
//  Browserino
//
//  Created by Aleksandr Strizhnev on 10.06.2024.
//

import SwiftUI

struct AboutTab: View {
    var body: some View {
        VStack {
            Spacer()

            Image(nsImage: NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath))
                .resizable()
                .frame(width: 128, height: 128)

            Text(
                "Browserino v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as! String)"
            )
            .font(.title)
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)

            Spacer()
                .frame(height: 16)

            Button(action: {
                NSWorkspace.shared.open(
                    URL(string: "https://github.com/AlexStrNik/Browserino/")!
                )
            }) {
                Text("Upstream: github.com/AlexStrNik/Browserino")
            }
            .buttonStyle(.link)

            Spacer()
                .frame(height: 8)

            Button(action: {
                NSWorkspace.shared.open(
                    URL(string: "https://github.com/Ansi007/Browserino")!
                )
            }) {
                Text("This fork: github.com/Ansi007/Browserino")
            }
            .buttonStyle(.link)

            Spacer()
                .frame(height: 20)

            (
                Text("Chromium profile selection and related changes in this fork: ")
                    + Text("Ansi007").fontWeight(.semibold)
                    + Text(" (github.com/Ansi007).")
            )
            .font(.callout)
            .multilineTextAlignment(.center)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)

            Spacer()
                .frame(height: 12)

            Text("Thanks to @byt3m4st3r, @mihado, @ventz and others for contributions to the upstream project.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)

            Spacer()
        }
        .padding(20)
    }
}

#Preview {
    AboutTab()
}

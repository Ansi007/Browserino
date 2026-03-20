//
//  ProfilesTab.swift
//  Browserino
//
//  Chromium profile detection and per-browser prompt toggles.
//

import AppKit
import SwiftUI

struct ProfilesTab: View {
    @AppStorage("browsers") private var browsers: [URL] = []
    @AppStorage("profilesEnabled") private var profilesEnabled: [String: Bool] = [:]

    @State private var rescanTick = 0

    private var chromiumBrowsers: [(url: URL, bundle: Bundle)] {
        _ = rescanTick
        return browsers.compactMap { url -> (URL, Bundle)? in
            guard let bundle = Bundle(url: url),
                  let id = bundle.bundleIdentifier,
                  BrowserUtil.isChromiumBrowser(bundleIdentifier: id)
            else {
                return nil
            }
            return (url, bundle)
        }
    }

    private func profilesOnBinding(bundleId: String) -> Binding<Bool> {
        Binding(
            get: { profilesEnabled[bundleId] != false },
            set: { enabled in
                if enabled {
                    profilesEnabled.removeValue(forKey: bundleId)
                } else {
                    profilesEnabled[bundleId] = false
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Rescan profiles") {
                    rescanTick &+= 1
                }
                Text("Re-read Chromium “Local State” files from disk.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if chromiumBrowsers.isEmpty {
                Text("No Chromium-based browsers (Chrome, Brave, Edge, …) in your browser list. Add them under Browsers or run Rescan in General.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                List {
                    ForEach(chromiumBrowsers, id: \.bundle.bundlePath) { item in
                        let bundleId = item.bundle.bundleIdentifier!
                        let name = (item.bundle.infoDictionary?["CFBundleName"] as? String) ?? bundleId
                        let profiles = BrowserUtil.loadProfiles(for: item.url)

                        Section {
                            Toggle(
                                "Show separate rows per profile in link prompt",
                                isOn: profilesOnBinding(bundleId: bundleId)
                            )
                            .padding(.vertical, 4)

                            if profilesEnabled[bundleId] != false, !profiles.isEmpty {
                                ForEach(profiles) { profile in
                                    HStack {
                                        Text(profile.profileDisplayName)
                                            .font(.system(size: 13))
                                        Spacer()
                                        Text(profile.profileDirectoryName)
                                            .font(.system(size: 12).monospaced())
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.leading, 8)
                                }
                            } else if profiles.isEmpty {
                                Text("No profiles found (missing or unreadable Local State).")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } header: {
                            HStack {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: item.bundle.bundlePath))
                                    .resizable()
                                    .frame(width: 24, height: 24)
                                Text(name)
                                    .font(.headline)
                            }
                        }
                    }
                }
            }

            Text(
                "When enabled and a browser has multiple profiles, the prompt lists one row per profile. Single-profile browsers stay as one row. Safari and other non-Chromium browsers are unchanged."
            )
            .font(.subheadline)
            .foregroundStyle(.primary.opacity(0.5))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.bottom, 20)
    }
}

#Preview {
    ProfilesTab()
        .frame(width: 500, height: 400)
}

//
//  PromptView.swift
//  Browserino
//
//  Created by Aleksandr Strizhnev on 06.06.2024.
//

import AppKit
import SwiftUI

private struct BrowserPromptEntry: Identifiable {
    var id: String
    let browserURL: URL
    let bundle: Bundle
    let profileDirectory: String?
    let profile: BrowserProfile?
    let browserDisplayName: String
    let shortcut: String?
}

struct PromptView: View {
    @AppStorage("browsers") private var browsers: [URL] = []
    @AppStorage("hiddenBrowsers") private var hiddenBrowsers: [URL] = []
    @AppStorage("apps") private var apps: [App] = []
    @AppStorage("shortcuts") private var shortcuts: [String: String] = [:]
    @AppStorage("profilesEnabled") private var profilesEnabled: [String: Bool] = [:]

    @AppStorage("copy_closeAfterCopy") private var closeAfterCopy: Bool = false
    @AppStorage("copy_alternativeShortcut") private var alternativeShortcut: Bool = false
    @AppStorage("apps_atTop") private var appsAtTop: Bool = true

    let urls: [URL]

    @State private var opacityAnimation = 0.0
    @State private var selected = 0
    @FocusState private var focused: Bool

    var appsForUrls: [App] {
        urls.flatMap { url in
            return apps.filter { app in
                url.matchesHost(app.host)
            }
        }
        .filter {
            !browsers.contains($0.app)
        }
    }

    var visibleBrowsers: [URL] {
        browsers.filter { !hiddenBrowsers.contains($0) }
    }

    /// When `true`, show per-profile rows for Chromium browsers that have multiple profiles.
    private func profilesFeatureOn(for bundleId: String) -> Bool {
        profilesEnabled[bundleId] != false
    }

    private var browserEntries: [BrowserPromptEntry] {
        visibleBrowsers.flatMap { browserURL -> [BrowserPromptEntry] in
            guard let bundle = Bundle(url: browserURL),
                  let bid = bundle.bundleIdentifier
            else {
                return []
            }
            let name = (bundle.infoDictionary?["CFBundleName"] as? String) ?? bid
            let profiles = BrowserUtil.loadProfiles(for: browserURL)

            if BrowserUtil.isChromiumBrowser(bundleIdentifier: bid),
               profilesFeatureOn(for: bid),
               profiles.count > 1
            {
                return profiles.enumerated().map { index, profile in
                    BrowserPromptEntry(
                        id: "\(browserURL.path)|\(profile.profileDirectoryName)",
                        browserURL: browserURL,
                        bundle: bundle,
                        profileDirectory: profile.profileDirectoryName,
                        profile: profile,
                        browserDisplayName: name,
                        shortcut: index == 0 ? shortcuts[bid] : nil
                    )
                }
            }

            return [
                BrowserPromptEntry(
                    id: browserURL.path,
                    browserURL: browserURL,
                    bundle: bundle,
                    profileDirectory: nil,
                    profile: nil,
                    browserDisplayName: name,
                    shortcut: shortcuts[bid]
                ),
            ]
        }
    }

    private var totalItemCount: Int {
        appsForUrls.count + browserEntries.count
    }

    func openUrlsInApp(app: App) {
        let urls =
            if app.schemeOverride.isEmpty {
                urls
            } else {
                urls.map {
                    let url = NSURLComponents.init(
                        url: $0,
                        resolvingAgainstBaseURL: true
                    )
                    url!.scheme = app.schemeOverride

                    return url!.url!
                }
            }

        BrowserUtil.openURL(
            urls,
            app: app.app,
            isIncognito: false,
            profileDirectory: nil
        )
    }

    private func openBrowserEntry(_ entry: BrowserPromptEntry, isIncognito: Bool) {
        BrowserUtil.openURL(
            urls,
            app: entry.browserURL,
            isIncognito: isIncognito,
            profileDirectory: entry.profileDirectory
        )
    }

    @ViewBuilder
    private func browserRowView(entry: BrowserPromptEntry, globalIndex: Int) -> some View {
        if let profile = entry.profile {
            ProfilePromptItem(
                profile: profile,
                browserDisplayName: entry.browserDisplayName,
                bundle: entry.bundle,
                shortcut: entry.shortcut
            ) {
                openBrowserEntry(entry, isIncognito: NSEvent.modifierFlags.contains(.shift))
            }
            .id(globalIndex)
            .buttonStyle(
                SelectButtonStyle(
                    selected: selected == globalIndex
                )
            )
        } else {
            PromptItem(
                browser: entry.browserURL,
                urls: urls,
                bundle: entry.bundle,
                shortcut: entry.shortcut
            ) {
                openBrowserEntry(entry, isIncognito: NSEvent.modifierFlags.contains(.shift))
            }
            .id(globalIndex)
            .buttonStyle(
                SelectButtonStyle(
                    selected: selected == globalIndex
                )
            )
        }
    }

    var body: some View {
        VStack {
            ScrollViewReader { scrollViewProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        if !appsForUrls.isEmpty && appsAtTop {
                            ForEach(Array(appsForUrls.enumerated()), id: \.offset) { index, app in
                                if let bundle = Bundle(url: app.app) {
                                    PromptItem(
                                        browser: app.app,
                                        urls: urls,
                                        bundle: bundle,
                                        shortcut: shortcuts[bundle.bundleIdentifier!]
                                    ) {
                                        openUrlsInApp(app: app)
                                    }
                                    .id(index)
                                    .buttonStyle(
                                        SelectButtonStyle(
                                            selected: selected == index
                                        )
                                    )
                                }
                            }

                            Divider()
                        }

                        ForEach(Array(browserEntries.enumerated()), id: \.1.id) { offset, entry in
                            let globalIndex = offset + (appsAtTop ? appsForUrls.count : 0)
                            browserRowView(entry: entry, globalIndex: globalIndex)
                        }

                        if !appsForUrls.isEmpty && !appsAtTop {
                            Divider()

                            ForEach(Array(appsForUrls.enumerated()), id: \.offset) { index, app in
                                if let bundle = Bundle(url: app.app) {
                                    PromptItem(
                                        browser: app.app,
                                        urls: urls,
                                        bundle: bundle,
                                        shortcut: shortcuts[bundle.bundleIdentifier!]
                                    ) {
                                        openUrlsInApp(app: app)
                                    }
                                    .id(browserEntries.count + index)
                                    .buttonStyle(
                                        SelectButtonStyle(
                                            selected: selected == browserEntries.count + index
                                        )
                                    )
                                }
                            }
                        }
                    }
                }
                .focusable()
                .focusEffectDisabledCompat()
                .focused($focused)
                .onMoveCommand { command in
                    if command == .up {
                        selected = max(0, selected - 1)
                        scrollViewProxy.scrollTo(selected, anchor: .center)
                    } else if command == .down {
                        selected = min(max(0, totalItemCount - 1), selected + 1)
                        scrollViewProxy.scrollTo(selected, anchor: .center)
                    }
                }
                .background {
                    Button(action: {
                        handleDefaultAction(isIncognito: false)
                    }) {}
                    .opacity(0)
                    .keyboardShortcut(.defaultAction)

                    Button(action: {
                        handleDefaultAction(isIncognito: true)
                    }) {}
                    .opacity(0)
                    .keyboardShortcut(.return, modifiers: [.shift])

                    Button(action: {
                        NSApplication.shared.keyWindow?.close()
                    }) {}
                    .opacity(0)
                    .keyboardShortcut(.cancelAction)
                }
                .onAppear {
                    focused.toggle()
                    withAnimation(.interactiveSpring(duration: 0.3)) {
                        opacityAnimation = 1
                    }
                }
                .scrollEdgeEffectDisabledCompat()
            }

            Divider()

            if let host = urls.first?.host() {
                Button(action: {
                    let pasteboard = NSPasteboard.general
                    pasteboard.declareTypes([.string], owner: nil)
                    pasteboard.setString(urls.first?.absoluteString ?? "", forType: .string)

                    if closeAfterCopy {
                        NSApplication.shared.keyWindow?.close()
                    }
                }) {
                    Text(
                        host
                    )
                }
                .buttonStyle(.plain)
                .keyboardShortcut(
                    KeyEquivalent("c"),
                    modifiers: alternativeShortcut ? [.command] : [.command, .option]
                )
                .toolTip(urls.first?.absoluteString ?? "")
            }
        }
        .padding(12)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(BlurredView())
        .opacity(opacityAnimation)
        .edgesIgnoringSafeArea(.all)
    }

    private func handleDefaultAction(isIncognito: Bool) {
        if appsAtTop {
            if selected < appsForUrls.count {
                openUrlsInApp(app: appsForUrls[selected])
            } else {
                let idx = selected - appsForUrls.count
                guard idx >= 0, idx < browserEntries.count else { return }
                openBrowserEntry(browserEntries[idx], isIncognito: isIncognito)
            }
        } else {
            if selected < browserEntries.count {
                openBrowserEntry(browserEntries[selected], isIncognito: isIncognito)
            } else {
                let idx = selected - browserEntries.count
                guard idx >= 0, idx < appsForUrls.count else { return }
                openUrlsInApp(app: appsForUrls[idx])
            }
        }
    }
}

#Preview {
    PromptView(urls: [])
}

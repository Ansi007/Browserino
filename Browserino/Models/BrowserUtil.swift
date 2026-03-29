//  BrowserUtil.swift
//  Browserino
//
//  Created by byt3m4st3r.
//

import AppKit
import Foundation
import SwiftUI

class BrowserUtil {
    @AppStorage("directories") private static var directories: [Directory] = []
    @AppStorage("privateArgs") private static var privateArgs: [String: String] = [:]

    /// Relative paths from the user home directory to Chromium user-data roots.
    static let chromiumUserDataRelativePaths: [String: String] = [
        "com.google.Chrome": "Library/Application Support/Google/Chrome",
        "com.google.Chrome.beta": "Library/Application Support/Google/Chrome Beta",
        "com.google.Chrome.dev": "Library/Application Support/Google/Chrome Dev",
        "com.google.Chrome.canary": "Library/Application Support/Google/Chrome Canary",
        "com.brave.Browser": "Library/Application Support/BraveSoftware/Brave-Browser",
        "com.microsoft.edgemac": "Library/Application Support/Microsoft Edge",
        "org.chromium.Chromium": "Library/Application Support/Chromium",
    ]

    private static let skippedProfileDirectories: Set<String> = [
        "System Profile",
        "Guest Profile",
    ]

    static func isChromiumBrowser(bundleIdentifier: String) -> Bool {
        chromiumUserDataRelativePaths[bundleIdentifier] != nil
    }

    /// Absolute URL of the Chromium user-data directory for this app, if known.
    static func chromiumUserDataURL(forBundleIdentifier bundleIdentifier: String) -> URL? {
        guard let relative = chromiumUserDataRelativePaths[bundleIdentifier] else {
            return nil
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(relative, isDirectory: true)
    }

    static func loadProfiles(for browserURL: URL) -> [BrowserProfile] {
        guard let bundle = Bundle(url: browserURL),
              let bundleId = bundle.bundleIdentifier,
              let userDataURL = chromiumUserDataURL(forBundleIdentifier: bundleId)
        else {
            return []
        }

        let localStateURL = userDataURL.appendingPathComponent("Local State", isDirectory: false)
        guard let data = try? Data(contentsOf: localStateURL),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let profile = root["profile"] as? [String: Any],
              let infoCache = profile["info_cache"] as? [String: Any]
        else {
            return []
        }

        var result: [BrowserProfile] = []
        for (dirName, value) in infoCache {
            guard !skippedProfileDirectories.contains(dirName),
                  let entry = value as? [String: Any]
            else {
                continue
            }

            let displayName =
                (entry["name"] as? String)
                ?? (entry["shortcut_name"] as? String)
                ?? dirName

            result.append(
                BrowserProfile(
                    browserURL: browserURL,
                    bundleIdentifier: bundleId,
                    profileDirectoryName: dirName,
                    profileDisplayName: displayName
                )
            )
        }

        return result.sorted { lhs, rhs in
            sortProfileDirectories(lhs.profileDirectoryName, rhs.profileDirectoryName)
        }
    }

    private static func sortProfileDirectories(_ a: String, _ b: String) -> Bool {
        if a == "Default" { return true }
        if b == "Default" { return false }
        let na = profileSortIndex(a)
        let nb = profileSortIndex(b)
        if na != nb { return na < nb }
        return a.localizedCaseInsensitiveCompare(b) == .orderedAscending
    }

    /// "Profile 12" sorts numerically; unknown patterns sort last by name.
    private static func profileSortIndex(_ name: String) -> Int {
        let prefix = "Profile "
        if name.hasPrefix(prefix),
           let n = Int(name.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces))
        {
            return n
        }
        return Int.max
    }

    static func loadBrowsers(
        oldBrowsers: [URL]
    ) -> [URL] {
        if directories.isEmpty {
            let defaultDirectory = Directory(directoryPath: "/Applications")
            directories.append(defaultDirectory)
        }

        let validDirectories = directories.map { $0.directoryPath }

        guard let url = URL(string: "https:") else {
            return []
        }

        let urlsForApplications = NSWorkspace.shared.urlsForApplications(toOpen: url)

        var filteredUrlsForApplications = urlsForApplications.filter { urlsForApplication in
            validDirectories.contains { urlsForApplication.path.hasPrefix($0) }
        }

        if let browserino = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "xyz.alexstrnik.Browserino") {
            filteredUrlsForApplications.removeAll { $0 == browserino }
        }

        if let safari = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") {
            if !filteredUrlsForApplications.contains(safari) {
                filteredUrlsForApplications.append(safari)
            }
        }

        var oldPositions: [URL: Int] = [:]
        for (index, browser) in oldBrowsers.enumerated() {
            oldPositions[browser] = index
        }

        filteredUrlsForApplications.sort { browser1, browser2 in
            if let pos1 = oldPositions[browser1], let pos2 = oldPositions[browser2] {
                return pos1 < pos2
            } else if oldPositions[browser1] != nil {
                return true
            } else if oldPositions[browser2] != nil {
                return false
            }

            return true
        }

        return filteredUrlsForApplications
    }

    static func openURL(
        _ urls: [URL],
        app: URL,
        isIncognito: Bool,
        profileDirectory: String? = nil
    ) {
        guard let bundle = Bundle(url: app) else {
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        var args: [String] = []

        if let profileDirectory {
            args.append("--profile-directory=\(profileDirectory)")
        }

        if isIncognito, let privateArg = privateArgs[bundle.bundleIdentifier!] {
            args.append(privateArg)
        }

        if !args.isEmpty {
            configuration.createsNewApplicationInstance = true
            configuration.arguments = args + urls.map(\.absoluteString)
        }

        NSWorkspace.shared.open(
            args.isEmpty ? urls : [],
            withApplicationAt: app,
            configuration: configuration
        )
    }
}

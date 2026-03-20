//
//  BrowserProfile.swift
//  Browserino
//
//  Represents a Chromium user profile (Chrome, Brave, Edge, etc.).
//

import Foundation

struct BrowserProfile: Hashable, Codable, Identifiable {
    var browserURL: URL
    var bundleIdentifier: String
    /// Directory name under the browser user-data folder (e.g. "Default", "Profile 1").
    var profileDirectoryName: String
    /// Human-readable name from Local State / Preferences.
    var profileDisplayName: String

    var id: String {
        "\(browserURL.path)|\(profileDirectoryName)"
    }
}

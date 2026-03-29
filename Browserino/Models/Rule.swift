//
//  Rule.swift
//  Browserino
//
//  Created by Aleksandr Strizhnev on 02.12.2024.
//

import Foundation

struct Rule: Hashable, Codable {
    var regex: String
    var app: URL
    /// Chromium profile directory name (e.g. "Profile 1"). Nil = browser default / last used.
    var profileDirectory: String?
}

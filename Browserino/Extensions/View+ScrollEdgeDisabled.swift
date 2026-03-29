//
//  View+ScrollClipDisabled.swift
//  Browserino
//
//  Created by Aleksandr Strizhnev on 03.09.2025.
//

import SwiftUI

extension View {
    /// Scroll edge styling varies by SDK; keep a stable no-op fallback so the project builds across Xcode versions.
    @ViewBuilder
    func scrollEdgeEffectDisabledCompat() -> some View {
        self
    }
}

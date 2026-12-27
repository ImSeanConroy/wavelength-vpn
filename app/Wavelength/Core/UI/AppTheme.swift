//
//  AppTheme.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import SwiftUI

enum AppTheme {
    /// Pale grey page background.
    static let mist = Color(light: 0xE6E6E6, dark: 0x0B1B29)

    /// Deeper blue: the upper diagonal band.
    static let azure = Color(light: 0x6DB6ED, dark: 0x16496F)

    /// Lighter blue: fills everything below the band.
    static let sky = Color(light: 0x80C8ED, dark: 0x1D5D8A)

    /// Raised surface for the panel and list rows.
    static let panel = Color(light: 0xF8FBFD, dark: 0x10283B)

    /// Primary text and the filled power button.
    static let ink = Color(light: 0x0B2A42, dark: 0xEAF4FB)

    /// Secondary text. Readable on every colour above.
    static let inkSoft = Color(light: 0x1F3D56, dark: 0xB9D2E3)
}

private extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

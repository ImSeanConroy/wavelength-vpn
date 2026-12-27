//
//  WavelengthApp.swift
//  Wavelength
//
//  Created by Sean Conroy on 25/12/2026.
//

import SwiftUI

@main
struct WavelengthApp: App {
    @State private var vpn = VPNManager()
    
    var body: some Scene {
        WindowGroup {
            DashboardView().environment(vpn)
        }
    }
}

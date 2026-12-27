//
//  VPNManager.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import Foundation
import NetworkExtension
import Observation

/// Stub so the UI builds. The real logic is added in Milestone 5.
@Observable
final class VPNManager {
    private(set) var status: NEVPNStatus = .invalid
    private(set) var connectedDate: Date?
    var lastError: String?

    func load() async {}
    func connect(to server: VPNServer) async {}
    func disconnect() {}
}

extension NEVPNStatus {
    var label: String {
        switch self {
        case .connected:     "Connected"
        case .connecting:    "Connecting…"
        case .disconnecting: "Disconnecting…"
        case .reasserting:   "Reconnecting…"
        case .disconnected, .invalid: "Disconnected"
        @unknown default:    "Unknown"
        }
    }

    var description: String {
        switch self {
        case .connected:     "Your connection is protected"
        case .connecting:    "Establishing secure connection…"
        case .disconnecting: "Closing secure connection…"
        case .reasserting:   "Restoring secure connection…"
        case .disconnected, .invalid: "Your connection is not protected"
        @unknown default:    "Your connection is not protected"
        }
    }

    var icon: String {
        switch self {
        case .connected:     "checkmark.shield.fill"
        case .connecting, .disconnecting, .reasserting: "shield.lefthalf.filled"
        case .disconnected, .invalid: "shield.slash"
        @unknown default:    "shield.slash"
        }
    }

    var isActive: Bool { [.connected, .connecting, .reasserting].contains(self) }
}

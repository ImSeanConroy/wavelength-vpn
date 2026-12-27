//
//  VPNManager.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import Foundation
import NetworkExtension
import Observation

@MainActor
@Observable
final class VPNManager {
    private(set) var status: NEVPNStatus = .invalid
    private(set) var connectedDate: Date?
    var lastError: String?

    @ObservationIgnored private var manager: NETunnelProviderManager?
    @ObservationIgnored private var statusObserver: NSObjectProtocol?

    private static let tunnelBundleID = "com.yourdomain.Wavelength.tunnel"

    /// Load the existing Wavelength configuration (if any) and start observing status.
    func load() async {
        observeStatus()
        do {
            manager = try await NETunnelProviderManager.loadAllFromPreferences().first
            refreshStatus()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func connect(to server: VPNServer) async {
        lastError = nil
        do {
            _ = try DeviceKey.publicKey()   // ensures a device key exists before the tunnel needs it

            let manager = self.manager ?? NETunnelProviderManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.tunnelBundleID
            proto.serverAddress = server.endpoint          // shown in iOS Settings → VPN
            proto.providerConfiguration = [                // public data only, no secrets
                "serverID": server.id,
                "endpoint": server.endpoint,
                "serverPublicKey": server.publicKey,
                "clientAddresses": server.clientAddresses,
                "dns": server.dns,
            ]

            manager.protocolConfiguration = proto
            manager.localizedDescription = "Wavelength"
            manager.isEnabled = true

            try await manager.saveToPreferences()   // first time: iOS asks "Add VPN Configurations?"
            try await manager.loadFromPreferences() // required after saving, or the first start can fail
            self.manager = manager

            try manager.connection.startVPNTunnel()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
    }

    private func observeStatus() {
        guard statusObserver == nil else { return }
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshStatus() }
        }
    }

    private func refreshStatus() {
        status = manager?.connection.status ?? .invalid
        connectedDate = manager?.connection.connectedDate
    }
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

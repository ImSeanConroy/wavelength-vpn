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
    private(set) var downloadMbps: Double?
    private(set) var uploadMbps: Double?
    private(set) var pingMs: Int?
    var lastError: String?

    @ObservationIgnored private var manager: NETunnelProviderManager?
    @ObservationIgnored private var statusObserver: NSObjectProtocol?
    @ObservationIgnored private var statsTask: Task<Void, Never>?
    @ObservationIgnored private var pingTask: Task<Void, Never>?

    private static let tunnelBundleID = "uk.co.imseanconroy.Wavelength.WavelengthTunnel"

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
        if status == .connected {
            startStatsPolling()
            startPinging()
        } else {
            stopStatsPolling()
            stopPinging()
        }
    }

    // MARK: Live speeds

    private func startStatsPolling() {
        guard statsTask == nil, let session = manager?.connection as? NETunnelProviderSession else { return }
        statsTask = Task { [weak self] in
            while !Task.isCancelled {
                if let stats = await Self.fetchStats(from: session),
                   let connectedDate = self?.connectedDate {
                    let seconds = Date().timeIntervalSince(connectedDate)
                    self?.downloadMbps = Self.mbps(stats.received, seconds)
                    self?.uploadMbps = Self.mbps(stats.sent, seconds)
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func stopStatsPolling() {
        statsTask?.cancel()
        statsTask = nil
        downloadMbps = nil
        uploadMbps = nil
    }

    // MARK: Ping

    private func startPinging() {
        guard pingTask == nil, let gateway = tunnelGateway else { return }
        pingTask = Task { [weak self] in
            while !Task.isCancelled {
                let milliseconds = await Task.detached { Pinger.ping(gateway) }.value
                guard !Task.isCancelled else { break }
                self?.pingMs = milliseconds.map { max(1, Int($0.rounded())) }
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func stopPinging() {
        pingTask?.cancel()
        pingTask = nil
        pingMs = nil
    }

    private var tunnelGateway: String? {
        let settings = (manager?.protocolConfiguration as? NETunnelProviderProtocol)?.providerConfiguration
        guard let addresses = settings?["clientAddresses"] as? [String], let ipv4 = addresses.first(where: { !$0.contains(":") }) else { return nil }
        var parts = ipv4.split(separator: "/")[0].split(separator: ".").map(String.init)
        guard parts.count == 4 else { return nil }
        parts[3] = "1"
        return parts.joined(separator: ".")
    }

    private static func fetchStats(from session: NETunnelProviderSession) async -> TrafficStats? {
        await withCheckedContinuation { continuation in
            do {
                try session.sendProviderMessage(TrafficStats.requestMessage) { data in
                    continuation.resume(returning: data.flatMap { try? JSONDecoder().decode(TrafficStats.self, from: $0) })
                }
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }

    private static func mbps(_ bytes: UInt64, _ seconds: Double) -> Double {
        guard seconds >= 1 else { return 0 }
        return Double(bytes) * 8 / seconds / 1_000_000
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

//
//  TrafficStats.swift
//  Wavelength
//
//  Shared between the app and the tunnel: the tunnel reports WireGuard's
//  byte counters, the app turns the change per second into speeds.
//

import Foundation

struct TrafficStats: Codable, Sendable {
    static let requestMessage = Data("stats".utf8)

    var received: UInt64   // bytes downloaded through the tunnel
    var sent: UInt64       // bytes uploaded through the tunnel

    /// Sums rx_bytes / tx_bytes from WireGuard's runtime configuration (wg UAPI format).
    init(runtimeConfiguration: String) {
        var received: UInt64 = 0
        var sent: UInt64 = 0
        for line in runtimeConfiguration.split(separator: "\n") {
            if line.hasPrefix("rx_bytes="), let value = UInt64(line.dropFirst(9)) { received += value }
            if line.hasPrefix("tx_bytes="), let value = UInt64(line.dropFirst(9)) { sent += value }
        }
        self.received = received
        self.sent = sent
    }
}

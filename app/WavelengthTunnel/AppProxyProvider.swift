//
//  AppProxyProvider.swift
//  WavelengthTunnel
//
//  Created by Sean Conroy on 27/12/2026.
//

import NetworkExtension
import WireGuardKit
import os

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private let log = Logger(subsystem: "uk.co.imseanconroy.Wavelength.WavelengthTunnel", category: "tunnel")

    private lazy var adapter = WireGuardAdapter(with: self) { [log] _, message in
        log.debug("\(message, privacy: .public)")
    }

    enum TunnelError: Error { case invalidConfiguration(String) }

    override func startTunnel(options: [String: NSObject]?,
                              completionHandler: @escaping (Error?) -> Void) {
        let configuration: TunnelConfiguration
        do {
            configuration = try makeConfiguration()
        } catch {
            log.error("Bad configuration: \(String(describing: error), privacy: .public)")
            completionHandler(error)
            return
        }

        adapter.start(tunnelConfiguration: configuration) { [log] adapterError in
            if let adapterError {
                log.error("Adapter failed: \(String(describing: adapterError), privacy: .public)")
            }
            completionHandler(adapterError)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason,
                             completionHandler: @escaping () -> Void) {
        adapter.stop { _ in completionHandler() }
    }

    /// The app polls this once a second while connected to show live speeds.
    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        guard messageData == TrafficStats.requestMessage else {
            completionHandler?(nil)
            return
        }
        adapter.getRuntimeConfiguration { configuration in
            let stats = TrafficStats(runtimeConfiguration: configuration ?? "")
            completionHandler?(try? JSONEncoder().encode(stats))
        }
    }

    /// Public server details come from the saved VPN configuration;
    /// the private key comes from the shared Keychain and is never stored in VPN preferences.
    private func makeConfiguration() throws -> TunnelConfiguration {
        guard
            let proto = protocolConfiguration as? NETunnelProviderProtocol,
            let settings = proto.providerConfiguration,
            let endpointString = settings["endpoint"] as? String,
            let serverKeyString = settings["serverPublicKey"] as? String,
            let addressStrings = settings["clientAddresses"] as? [String],
            let dnsStrings = settings["dns"] as? [String]
        else { throw TunnelError.invalidConfiguration("missing provider settings") }

        guard
            let privateKeyString = KeychainStore.read(account: KeychainStore.deviceKeyAccount),
            let privateKey = PrivateKey(base64Key: privateKeyString)
        else { throw TunnelError.invalidConfiguration("missing device key") }

        guard
            let serverKey = PublicKey(base64Key: serverKeyString),
            let endpoint = Endpoint(from: endpointString)
        else { throw TunnelError.invalidConfiguration("bad server key or endpoint") }

        var interface = InterfaceConfiguration(privateKey: privateKey)
        interface.addresses = addressStrings.compactMap { IPAddressRange(from: $0) }
        interface.dns = dnsStrings.compactMap { DNSServer(from: $0) }

        var peer = PeerConfiguration(publicKey: serverKey)
        peer.endpoint = endpoint
        peer.allowedIPs = ["0.0.0.0/0", "::/0"].compactMap { IPAddressRange(from: $0) }
        peer.persistentKeepAlive = 25

        return TunnelConfiguration(name: "Wavelength", interface: interface, peers: [peer])
    }
}

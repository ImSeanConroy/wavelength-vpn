//
//  ServerCatalog.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

enum ServerCatalog {
    static let servers: [VPNServer] = [
        // Placeholder: fill in from `terraform output vpn_public_ips` (de) and the server's public key
        VPNServer(
            id: "fra", city: "Frankfurt", country: "Germany", flag: "🇩🇪",
            endpoint: "FRANKFURT_SERVER_IP:51820",
            publicKey: "FRANKFURT_SERVER_PUBLIC_KEY",
            clientAddresses: ["10.8.0.3/32", "fd42:8::3/128"],
            dns: ["1.1.1.1", "1.0.0.1"]
        ),
        // Placeholder: fill in from `terraform output vpn_public_ips` (fr) and the server's public key
        VPNServer(
            id: "par", city: "Paris", country: "France", flag: "🇫🇷",
            endpoint: "PARIS_SERVER_IP:51820",
            publicKey: "PARIS_SERVER_PUBLIC_KEY",
            clientAddresses: ["10.8.0.4/32", "fd42:8::4/128"],
            dns: ["1.1.1.1", "1.0.0.1"]
        ),
        // Placeholder: fill in from `terraform output vpn_public_ips` (jp) and the server's public key
        VPNServer(
            id: "tyo", city: "Tokyo", country: "Japan", flag: "🇯🇵",
            endpoint: "TOKYO_SERVER_IP:51820",
            publicKey: "TOKYO_SERVER_PUBLIC_KEY",
            clientAddresses: ["10.8.0.5/32", "fd42:8::5/128"],
            dns: ["1.1.1.1", "1.0.0.1"]
        ),
        // Placeholder: fill in from `terraform output vpn_public_ips` (us) and the server's public key
        VPNServer(
            id: "iad", city: "N. Virginia", country: "United States", flag: "🇺🇸",
            endpoint: "VIRGINIA_SERVER_IP:51820",
            publicKey: "VIRGINIA_SERVER_PUBLIC_KEY",
            clientAddresses: ["10.8.0.6/32", "fd42:8::6/128"],
            dns: ["1.1.1.1", "1.0.0.1"]
        ),
    ]

    static func server(id: String) -> VPNServer? { servers.first { $0.id == id } }
}

//
//  ServerCatalog.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

enum ServerCatalog {
    static let servers: [VPNServer] = [
        VPNServer(
            id: "fra", city: "Frankfurt", country: "Germany", flag: "🇩🇪",
            endpoint: "FRA_ELASTIC_IP:51820",
            publicKey: "FRA_SERVER_PUBLIC_KEY",
            clientAddresses: ["10.8.0.3/32", "fd42:8::3/128"],
            dns: ["1.1.1.1", "1.0.0.1"]
        ),
    ]

    static func server(id: String) -> VPNServer? { servers.first { $0.id == id } }
}

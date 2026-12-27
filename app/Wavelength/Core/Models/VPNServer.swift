//
//  VPNServer.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import Foundation

struct VPNServer: Identifiable, Codable, Hashable {
    let id: String              // "fra"
    let city: String
    let country: String
    let flag: String

    let endpoint: String        // "203.0.113.10:51820"
    let publicKey: String       // SERVER public key: safe to embed
    let clientAddresses: [String]
    let dns: [String]

    /// The endpoint without its port, e.g. "203.0.113.10".
    var host: String {
        guard let colon = endpoint.lastIndex(of: ":") else { return endpoint }
        return endpoint[..<colon].trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
    }
}

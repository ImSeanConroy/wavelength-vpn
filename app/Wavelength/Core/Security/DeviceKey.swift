//
//  DeviceKey.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import CryptoKit
import Foundation

enum DeviceKey {
    /// Returns the device's WireGuard public key, creating and storing a key pair on first use.
    static func publicKey() throws -> String {
        if let stored = KeychainStore.read(account: KeychainStore.deviceKeyAccount),
           let raw = Data(base64Encoded: stored),
           let key = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: raw) {
            return key.publicKey.rawRepresentation.base64EncodedString()
        }
        let key = Curve25519.KeyAgreement.PrivateKey()
        try KeychainStore.save(key.rawRepresentation.base64EncodedString(),
                               account: KeychainStore.deviceKeyAccount)
        return key.publicKey.rawRepresentation.base64EncodedString()
    }
}

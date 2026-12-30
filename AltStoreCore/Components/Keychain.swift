//
//  Keychain.swift
//  AltStore
//
//  Created by Riley Testut on 6/4/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

import Foundation
import KeychainAccess

import AltSign

@propertyWrapper
public struct KeychainItem<Value>
{
    public let key: String
    public let synchronizable: Bool
    
    public var wrappedValue: Value? {
        get {
            let keychain = self.synchronizable ? Keychain.shared.keychain : Keychain.shared.localKeychain
            switch Value.self
            {
            case is Data.Type: return try? keychain.getData(self.key) as? Value
            case is String.Type: return try? keychain.getString(self.key) as? Value
            default: return nil
            }
        }
        set {
            let keychain = self.synchronizable ? Keychain.shared.keychain : Keychain.shared.localKeychain
            switch Value.self
            {
            case is Data.Type: keychain[data: self.key] = newValue as? Data
            case is String.Type: keychain[self.key] = newValue as? String
            default: break
            }
        }
    }
    
    public init(key: String, synchronizable: Bool = true)
    {
        self.key = key
        self.synchronizable = synchronizable
    }
}

public class Keychain
{
    public static let shared = Keychain()
    
    fileprivate let keychain = KeychainAccess.Keychain(service: "com.rileytestut.AltStore").accessibility(.afterFirstUnlock).synchronizable(true)
    fileprivate let localKeychain = KeychainAccess.Keychain(service: "com.rileytestut.AltStore.Local").accessibility(.afterFirstUnlock).synchronizable(false)
    
    private let accountPasswords = KeychainAccess.Keychain(service: "com.rileytestut.AltStore.AccountPasswords").accessibility(.afterFirstUnlock).synchronizable(false)
    
    // Older releases stored a single signing identity for every team.
    public var legacySigningCertificatePrivateKey: Data? { try? self.keychain.getData("signingCertificatePrivateKey") }
    public var legacySigningCertificateSerialNumber: String? { try? self.keychain.getString("signingCertificateSerialNumber") }

    public var legacySigningCertificate: ALTCertificate? {
        guard let data = try? self.keychain.getData("signingCertificate"), !data.isEmpty else { return nil }
        return ALTCertificate(p12Data: data, password: nil)
    }

    public func signingCertificate(for teamIdentifier: String) -> ALTCertificate?
    {
        guard let data = try? self.keychain.getData("signingCertificate.\(teamIdentifier)"), !data.isEmpty else { return nil }
        return ALTCertificate(p12Data: data, password: nil)
    }

    public func storeSigningCertificate(_ certificate: ALTCertificate, for teamIdentifier: String)
    {
        guard let data = certificate.p12Data(), !data.isEmpty else { return }
        self.keychain[data: "signingCertificate.\(teamIdentifier)"] = data
    }
    
    @KeychainItem(key: "patreonAccessToken")
    public var patreonAccessToken: String?
    
    @KeychainItem(key: "patreonRefreshToken")
    public var patreonRefreshToken: String?
    
    @KeychainItem(key: "patreonCreatorAccessToken")
    public var patreonCreatorAccessToken: String?
    
    @KeychainItem(key: "patreonAccountID")
    public var patreonAccountID: String?
    
    @KeychainItem(key: "anisetteIdentityKey", synchronizable: false)
    public var anisetteIdentityKey: Data?

    @KeychainItem(key: "anisetteADIPB", synchronizable: false)
    public var anisetteADIPB: Data?
    
    @KeychainItem(key: "anisetteProvisioningClientInfo", synchronizable: false)
    public var anisetteProvisioningClientInfo: String?

    @KeychainItem(key: "devicePairingFile", synchronizable: false)
    public var devicePairingFile: Data?

    private init()
    {
    }

    public func appleIDPassword(forAccountID accountID: String, appleID: String) -> String?
    {
        if let password = try? self.accountPasswords.getString(accountID)
        {
            return password
        }

        return Self.legacyAppleIDPassword(for: appleID) { try? self.keychain.getString($0) }
    }

    // Older versions synced a single login. Only read its password for the account
    // already selected on this device. Authentication also verifies the account ID.
    static func legacyAppleIDPassword(for appleID: String, lookup: (String) -> String?) -> String?
    {
        guard let previousAppleID = lookup("appleIDEmailAddress"),
              previousAppleID.caseInsensitiveCompare(appleID) == .orderedSame else { return nil }

        return lookup("appleIDPassword")
    }

    public func setAppleIDPassword(_ password: String?, forAccountID accountID: String)
    {
        self.accountPasswords[accountID] = password
    }
    
    public func reset()
    {
        // Sign-out and first launch must not clear another device's credentials.
        try? self.accountPasswords.removeAll()
    }
}

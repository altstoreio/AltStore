//
//  AltTests+SigningAccount.swift
//  AltTests
//

import Security
import XCTest
@testable import AltStoreCore

extension AltTests
{
    func testLegacyPasswordIsOnlyReadForTheLocallySelectedEmail()
    {
        let legacy = ["appleIDEmailAddress": "A@example.invalid", "appleIDPassword": "old"]
        XCTAssertEqual(AltStoreCore.Keychain.legacyAppleIDPassword(for: "a@example.invalid") { legacy[$0] }, "old")

        let password = AltStoreCore.Keychain.legacyAppleIDPassword(for: "b@example.invalid") { key in
            XCTAssertNotEqual(key, "appleIDPassword")
            return legacy[key]
        }
        XCTAssertNil(password)
    }

    func testAppleIDPasswordsAreDeviceLocalAndAccountSpecific()
    {
        let keychain = AltStoreCore.Keychain.shared
        let firstAccount = UUID().uuidString
        let secondAccount = UUID().uuidString
        let email = "fixture@example.invalid"

        defer {
            keychain.setAppleIDPassword(nil, forAccountID: firstAccount)
            keychain.setAppleIDPassword(nil, forAccountID: secondAccount)
        }

        keychain.setAppleIDPassword("first", forAccountID: firstAccount)
        keychain.setAppleIDPassword("second", forAccountID: secondAccount)
        XCTAssertEqual(keychain.appleIDPassword(forAccountID: firstAccount, appleID: email), "first")
        XCTAssertEqual(keychain.appleIDPassword(forAccountID: secondAccount, appleID: email), "second")

        // Check the flags on the actual Keychain item, using only this test's unique account.
        var query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrAccount as String: firstAccount,
                                    kSecAttrSynchronizable as String: false]
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, nil), errSecSuccess)
        query[kSecAttrSynchronizable as String] = true
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, nil), errSecItemNotFound)
    }
}

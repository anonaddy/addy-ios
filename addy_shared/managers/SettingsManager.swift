//
//  SettingsManager.swift
//  addy
//
//  Created by Stijn van de Water on 06/05/2024.
//

import Foundation
#if os(iOS)
import UIKit
import UserNotifications
import CoreSpotlight
#endif

public class SettingsManager {
    public enum Prefs {
        case storeLogs
        case versionCode
        case notifyUpdates
        case notifyFailedDeliveries
        case notifyFailedDeliveriesType
        case notifyAccountNotifications
        case notifyAccountNotificationsOffers
        case notifyApiTokenExpiry
        case notifyCertificateExpiry
        case notifyDomainError
        case notifySubscriptionExpiry
        case mailtoActivityShowSuggestions
        case preferredMailClient
        case aliasSortFilter
        case pendingURLFromShareViewController
        case biometricEnabled
        case privacyMode
        case confirmAliasDeactivation
        case spotlightSearch
        case apiKey
        case baseUrl
        case userResource
        case userResourceExtended
        case backgroundServiceCacheMostActiveAliasesData
        case timesTheAppHasBeenOpened
        case startupPage
        case p12
        case p12Password

        // WatchOS
        case watchosSkipAliasCreateGuide
        case enableWatchKitQuickSetupDialog

        case backgroundServiceCacheFailedDeliveriesLatestId
        case backgroundServiceNotifiedFailedDeliveriesLatestId
        case backgroundServiceCacheAccountNotificationsCount
        case backgroundServiceCacheApiKeyExpiryLeftCount
        case backgroundServiceCacheCertificateExpiryLeftCount
        case backgroundServiceCacheSubscriptionExpiryLeftCount
        case backgroundServiceCacheDomainErrorCount
        case backgroundServiceCacheAccountNotificationsCountPrevious
        case backgroundServiceWatchAliasList
        case watchAliasShowDescription
        case backgroundServiceCacheWatchAliasData
        case backgroundServiceCacheWatchAliasDataPrevious
    }

    /*
     This user val is made for possible multiple user support. Defaulting to 1 for now.
     */
    private let user: Int
    private let prefs: UserDefaults?
    private let keychain = KeychainSwift()
    private let useKeychain: Bool

    private static var defaultSuiteName: String {
        #if os(watchOS)
            #if DEBUG
                return "group.host.stjin.addy.debug.watchkitapp"
            #else
                return "group.host.stjin.addy.watchkitapp"
            #endif
        #elseif os(iOS)
            #if DEBUG
                return "group.host.stjin.addy.debug"
            #else
                return "group.host.stjin.addy"
            #endif
        #else
            return "group.host.stjin.addy"
        #endif
    }

    public init(encrypted: Bool, user: Int = 1) {
        self.user = user
        useKeychain = encrypted

        let suiteName = Self.defaultSuiteName
        let hasAppGroup = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName) != nil

        if hasAppGroup {
            keychain.accessGroup = suiteName
            _ = keychain.getBool("__keychain_access_probe__")
            if keychain.lastResultCode == errSecMissingEntitlement {
                keychain.accessGroup = nil
            }
        } else {
            keychain.accessGroup = nil
        }

        if encrypted {
            prefs = nil
        } else {
            prefs = hasAppGroup ? UserDefaults(suiteName: suiteName) : UserDefaults.standard
        }
        #if DEBUG
            print("SettingsManager initialized with suiteName: \(suiteName), hasAppGroup: \(hasAppGroup), keychainAccessGroup: \(keychain.accessGroup ?? "default")")
        #endif
    }

    public func putSettingsBool(key: Prefs, boolean: Bool) {
        let userKey = "\(user)_\(key)"

        if useKeychain {
            keychain.set(boolean, forKey: userKey, withAccess: .accessibleAfterFirstUnlock)
        } else {
            prefs?.set(boolean, forKey: userKey)
        }
    }

    public func getSettingsBool(key: Prefs, default: Bool = false) -> Bool {
        let userKey = "\(user)_\(key)"

        if useKeychain {
            return keychain.getBool(userKey) ?? `default`
        } else {
            // Check if the object exists at all, else it will return false
            guard let result = prefs?.object(forKey: userKey) as? Bool else {
                return `default`
            }
            return result
        }
    }

    public func putSettingsString(key: Prefs, string: String) {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            keychain.set(string, forKey: userKey, withAccess: .accessibleAfterFirstUnlock)
        } else {
            prefs?.set(string, forKey: userKey)
        }
    }

    public func getSettingsString(key: Prefs) -> String? {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            return keychain.get(userKey)
        } else {
            return prefs?.string(forKey: userKey)
        }
    }
    
    public func putSettingsData(key: Prefs, data: Data?) {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            if let data = data {
                keychain.set(data, forKey: userKey, withAccess: .accessibleAfterFirstUnlock)
            } else {
                keychain.delete(userKey)
            }
        } else {
            prefs?.set(data, forKey: userKey)
        }
    }

    public func getSettingsData(key: Prefs) -> Data? {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            return keychain.getData(userKey)
        } else {
            return prefs?.data(forKey: userKey)
        }
    }

    public func putSettingsInt(key: Prefs, int: Int) {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            keychain.set("\(int)", forKey: userKey, withAccess: .accessibleAfterFirstUnlock)
        } else {
            prefs?.set(int, forKey: userKey)
        }
    }

    public func getSettingsInt(key: Prefs, default: Int = 0) -> Int {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            return Int(keychain.get(userKey) ?? String(`default`)) ?? `default`
        } else {
            if let value = prefs?.object(forKey: userKey) as? Int {
                return value
            } else {
                // This line will be executed if the key does not exist
                return `default`
            }
        }
    }

    public func putStringSet(key: Prefs, mutableSet: Set<String>) {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            let array = Array(mutableSet)
            if let data = try? JSONEncoder().encode(array) {
                keychain.set(data, forKey: userKey, withAccess: .accessibleAfterFirstUnlock)
            }
        } else {
            prefs?.set(Array(mutableSet), forKey: userKey)
        }
    }

    public func getStringSet(key: Prefs) -> Set<String>? {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            if let data = keychain.getData(userKey),
               let array = try? JSONDecoder().decode([String].self, from: data)
            {
                return Set(array)
            }
            return Set()
        } else {
            guard let array = prefs?.array(forKey: userKey) as? [String] else {
                return Set()
            }
            return Set(array)
        }
    }

    public func removeSetting(key: Prefs) {
        let userKey = "\(user)_\(key)"
        if useKeychain {
            keychain.delete(userKey)
        } else {
            prefs?.removeObject(forKey: userKey)
        }
    }

    private func clearAllData() {
        if useKeychain {
            keychain.clear()
        } else {
            if let keys = prefs?.dictionaryRepresentation().keys {
                for key in keys {
                    prefs?.removeObject(forKey: key)
                }
            }
        }

        #if DEBUG
        // Don't clear logs on debug
        #else
            LoggingHelper().clearLogs()
        #endif
    }

    /*
     Clears all the settings
      */

    public func clearSettingsAndCloseApp() {
        #if os(iOS)
            // Clear shortcuts and badges
            DispatchQueue.main.async {
                UIApplication.shared.shortcutItems = []

                // Reset badge number
                UNUserNotificationCenter.current().setBadgeCount(0) { error in
                    LoggingHelper().addLog(
                        importance: LogImportance.critical,
                        error: "Cannot set badge to 0",
                        method: "MainView.newPhase",
                        extra: error.debugDescription
                    )
                }

                CSSearchableIndex.default().deleteAllSearchableItems { error in
                    if let error = error {
                        LoggingHelper().addLog(
                            importance: LogImportance.critical,
                            error: "Cannot delete searchable items: \(error.localizedDescription)",
                            method: "SettingsManager.clearSettingsAndCloseApp",
                            extra: nil
                        )
                    }
                }
            }
        #endif

        SettingsManager(encrypted: false).clearAllData()
        SettingsManager(encrypted: true).clearAllData()

        DispatchQueue.main.async {
            // remove API from memory (will also reset the viewstate)
            AppState.shared.apiKey = nil
        }
    }
}

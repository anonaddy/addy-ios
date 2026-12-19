//
//  UserResource.swift
//  addy_shared
//
//  Created by Stijn van de Water on 07/05/2024.
//

import Foundation

public enum Subscriptions: String, Sendable {
    case free = "free"
    case lite = "lite"
    case pro = "pro"
}

struct SingleUserResource: Codable, Sendable {
    var data: UserResource
}

public struct UserResourceExtended: Codable, Sendable {
    public var default_recipient_email: String

    public init(default_recipient_email: String) {
        self.default_recipient_email = default_recipient_email
    }
}

public struct UserResource: Codable, Sendable {
    public var id: String
    public var username: String
    public let disabled: Bool?
    public var from_name: String?
    public var email_subject: String?
    public var banner_location: String
    public var spam_warning_behaviour: String?
    public var wkd_auto_encrypt: Int?
    public var bandwidth: Int64
    public var username_count: Int
    public var username_limit: Int
    public var default_username_id: String
    public var default_recipient_id: String
    public var default_alias_domain: String
    public var default_alias_format: String
    public var alias_separator: String?
    public var custom_alias_random_characters: Bool?
    public var custom_alias_random_length: Int?
    public var custom_alias_random_charset: String?
    public var subscription: String? // Can be nil on selfhosted
    public var subscription_type: String? // Can be nil on selfhosted
    public var subscription_ends_at: String? // Can be nil on selfhosted
    public var family_plan_role: String?
    public var bandwidth_limit: Int64?
    public var recipient_count: Int
    public var recipient_limit: Int? // Can be nil on selfhosted
    public var active_domain_count: Int
    public var active_domain_limit: Int? // Can be nil on selfhosted
    public var active_shared_domain_alias_count: Int
    public var active_shared_domain_alias_limit: Int? // Can be nil on selfhosted
    public var active_rule_count: Int
    public var active_rule_limit: Int? // Can be nil on selfhosted
    public var total_emails_forwarded: Int
    public var total_emails_blocked: Int
    public var total_emails_replied: Int
    public var total_emails_sent: Int
    public var total_aliases: Int
    public var total_active_aliases: Int
    public var total_inactive_aliases: Int
    public var total_pinned_aliases: Int
    public var total_deleted_aliases: Int
    public var created_at: String
    public var updated_at: String

    public func hasUserFreeSubscription() -> Bool {
        // If user has a subscription
        if let userSubscription = subscription {
            // If free
            if userSubscription == Subscriptions.free.rawValue {
                return true
            }
        }
        return false
    }
}

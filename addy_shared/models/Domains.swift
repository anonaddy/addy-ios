//
//  Domains.swift
//  addy_shared
//
//  Created by Stijn van de Water on 20/05/2024.
//
struct SingleDomain: Codable, Sendable {
    let data: Domains
}

public struct Domains: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    let user_id: String
    public let domain: String
    public let description: String?
    public let from_name: String?
    public var aliases_count: Int?
    public var family_aliases_count: Int?
    public let aliases: [Aliases]?
    public let default_recipient: Recipients?
    public var active: Bool
    public var catch_all: Bool
    public var shared_with_family: Bool?
    public var default_attached_recipients_only: Bool?
    public var auto_create_regex: String?
    public let domain_verified_at: String?
    public let domain_mx_validated_at: String?
    public let domain_sending_verified_at: String?
    public let created_at: String
    public let updated_at: String
}

public struct DomainOptions: Codable, Sendable {
    public let data, sharedDomains: [String]
    public let defaultAliasDomain, defaultAliasFormat: String
}

public struct CheckDomainSendingResponse: Codable, Sendable {
    public let success: Bool?
    public let message: String?
    public let data: Domains

    public init(success: Bool? = nil, message: String? = nil, data: Domains) {
        self.success = success
        self.message = message
        self.data = data
    }
}

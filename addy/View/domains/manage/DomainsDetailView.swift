//
//  DomainsDetailView.swift
//  addy
//
//  Created by Stijn van de Water on 08/05/2024.
//

import addy_shared
import Lottie
import SwiftUI

struct DomainsDetailView: View {
    @EnvironmentObject var mainViewState: MainViewState

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Binding var shouldReloadDataInParent: Bool
    @State private var activeAlert: ActiveAlert = .deleteDomain
    @State private var showAlert: Bool = false
    @State private var isDeletingDomain: Bool = false
    @State private var errorAlertTitle = ""
    @State private var errorAlertMessage = ""
    @State private var domain: Domains? = nil
    @State private var errorText: String? = nil
    @State private var isActive: Bool = false
    @State private var catchAllEnabled: Bool = false
    @State private var sharedWithFamilyEnabled: Bool = false
    @State private var defaultAttachedRecipientsOnlyEnabled: Bool = false
    @State private var isSwitchingActiveState: Bool = false
    @State private var isSwitchingCatchAllEnabledState: Bool = false
    @State private var isSwitchingSharedWithFamilyState: Bool = false
    @State private var isSwitchingDefaultAttachedRecipientsOnlyState: Bool = false
    @State private var isPresentingEditDomainDescriptionBottomSheet: Bool = false
    @State private var isPresentingEditDomainFromNameBottomSheet: Bool = false
    @State private var isPresentingEditDomainRecipientsBottomSheet: Bool = false
    @State private var isPresentingEditDomainAutoCreateRegexBottomSheet: Bool = false
    @State private var aliasList: [String] = []
    @State private var totalForwarded: Int = 0
    @State private var totalBlocked: Int = 0
    @State private var totalReplies: Int = 0
    @State private var totalSent: Int = 0
    @State private var showAllAliases = false

    @State private var isCheckingDomainSending: Bool = false
    @State private var infoAlertTitle = ""
    @State private var infoAlertMessage = ""

    enum ActiveAlert {
        case deleteDomain, error, info
    }

    let domainId: String
    let domainDomain: String
    // Function to add aliases to the list

    var body: some View {
        #if DEBUG
            let _ = Self._printChanges()
        #endif

        Group {
            if let domain = domain {
                Form {
                Section {
                    Text(String(format: String(localized: "manage_domain_basic_info"),
                                domain.domain,
                                DateTimeUtils.convertStringToLocalTimeZoneString(domain.created_at),
                                DateTimeUtils.convertStringToLocalTimeZoneString(domain.updated_at),
                                DateTimeUtils.convertStringToLocalTimeZoneString(domain.domain_verified_at),
                                DateTimeUtils.convertStringToLocalTimeZoneString(domain.domain_mx_validated_at),
                                DateTimeUtils.convertStringToLocalTimeZoneString(domain.domain_sending_verified_at),
                                String(totalForwarded), String(totalBlocked), String(totalReplies), String(totalSent)))

                } header: {
                    Text(String(localized: "basic"))
                }.textCase(nil)

                Section {
                    VStack(alignment: .leading) {
                        if aliasList.isEmpty {
                            Text(String(localized: "no_aliases_directly_assigned"))
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                                .padding(.top, 5)
                        } else {
                            let aliasesToShow = showAllAliases ? aliasList : Array(aliasList.prefix(10))

                            Text(aliasesToShow.joined(separator: "\n"))
                                .font(.system(size: 14)) // Set initial font size
                                .minimumScaleFactor(0.5) // Set minimum scale factor to resize text
                                .padding(.top, 5)

                            if aliasList.count > 10 {
                                Button(action: {
                                    withAnimation {
                                        showAllAliases.toggle()
                                    }
                                }) {
                                    Text(showAllAliases ? String(localized: "show_less") : String(localized: "show_all"))
                                        .font(.system(size: 14, weight: .bold))
                                        .padding(.top, 5)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                } header: {
                    HStack(spacing: 6) {
                        Text(String(localized: "domain_aliases"))

                        if let count = domain.aliases_count, count > 0 {
                            Text("\(count)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                }.textCase(nil)

                Section {
                    AddyToggle(isOn: $isActive, isLoading: isSwitchingActiveState, title: domain.active ? String(localized: "domain_activated") : String(localized: "domain_deactivated"), description: String(localized: "domain_status_desc"))
                        .onChange(of: isActive) {
                            // Only fire when the value is NOT the same as the value already in the model
                            if isActive != domain.active {
                                self.isSwitchingActiveState = true

                                if domain.active {
                                    Task {
                                        await self.deactivateDomain(domain: domain)
                                    }
                                } else {
                                    Task {
                                        await self.activateDomain(domain: domain)
                                    }
                                }
                            }
                        }

                    AddyToggle(isOn: $catchAllEnabled, isLoading: isSwitchingCatchAllEnabledState, title: domain.catch_all ? String(localized: "catch_all_enabled") : String(localized: "catch_all_disabled"), description: String(localized: "catch_all_domain_desc"))
                        .onChange(of: catchAllEnabled) {
                            // Only fire when the value is NOT the same as the value already in the model
                            if catchAllEnabled != domain.catch_all {
                                self.isSwitchingCatchAllEnabledState = true

                                if domain.catch_all {
                                    Task {
                                        await self.disableCatchAll(domain: domain)
                                    }
                                } else {
                                    Task {
                                        await self.enableCatchAll(domain: domain)
                                    }
                                }
                            }
                        }

                    if AddyIo.isUsingHostedInstance() {
                        AddyToggle(isOn: $sharedWithFamilyEnabled, isLoading: isSwitchingSharedWithFamilyState, title: String(localized: "share_domain_with_family"), description: String(localized: "share_domain_with_family_desc"))
                            .disabled(mainViewState.userResource?.family_plan_role == nil)
                            .onChange(of: sharedWithFamilyEnabled) {
                                // Only fire when the value is NOT the same as the value already in the model
                                if sharedWithFamilyEnabled != (domain.shared_with_family ?? false) {
                                    if mainViewState.userResource?.family_plan_role == nil {
                                        sharedWithFamilyEnabled = domain.shared_with_family ?? false
                                        HapticHelper.playHapticFeedback(hapticType: .error)
                                        return
                                    }
                                    self.isSwitchingSharedWithFamilyState = true

                                    if domain.shared_with_family ?? false {
                                        Task {
                                            await self.stopSharingWithFamily(domain: domain)
                                        }
                                    } else {
                                        Task {
                                            await self.shareWithFamily(domain: domain)
                                        }
                                    }
                                }
                            }
                    }

                    AddyToggle(isOn: $defaultAttachedRecipientsOnlyEnabled, isLoading: isSwitchingDefaultAttachedRecipientsOnlyState, title: String(localized: "limit_replies_sends_new_aliases"), description: String(localized: "limit_replies_sends_new_aliases_desc"))
                        .onChange(of: defaultAttachedRecipientsOnlyEnabled) {
                            // Only fire when the value is NOT the same as the value already in the model
                            if defaultAttachedRecipientsOnlyEnabled != (domain.default_attached_recipients_only ?? false) {
                                self.isSwitchingDefaultAttachedRecipientsOnlyState = true

                                if domain.default_attached_recipients_only ?? false {
                                    Task {
                                        await self.disableDefaultAttachedRecipientsOnly(domain: domain)
                                    }
                                } else {
                                    Task {
                                        await self.enableDefaultAttachedRecipientsOnly(domain: domain)
                                    }
                                }
                            }
                        }

                    AddySection(title: String(localized: "description"), description: domain.description ?? String(localized: "domain_no_description"), leadingSystemimage: nil, trailingSystemimage: "pencil") {
                        isPresentingEditDomainDescriptionBottomSheet = true
                    }

                    AddySection(title: String(localized: "from_name"), description: getFromName(domain: domain), leadingSystemimage: nil, trailingSystemimage: "pencil") {
                        if !(mainViewState.userResource?.hasUserFreeSubscription() ?? true) {
                            isPresentingEditDomainFromNameBottomSheet = true
                        } else {
                            HapticHelper.playHapticFeedback(hapticType: .error)
                        }
                    }

                    AddySection(title: String(localized: "auto_create_regex"), description: getAutoCreateRegex(domain: domain), leadingSystemimage: nil, trailingSystemimage: "pencil") {
                        if !(mainViewState.userResource?.hasUserFreeSubscription() ?? true) {
                            isPresentingEditDomainAutoCreateRegexBottomSheet = true
                        } else {
                            HapticHelper.playHapticFeedback(hapticType: .error)
                        }
                    }

                    AddySection(title: String(localized: "recipients"), description: getDefaultRecipient(domain: domain), leadingSystemimage: nil, trailingSystemimage: "pencil") {
                        isPresentingEditDomainRecipientsBottomSheet = true
                    }

                    AddySectionButton(title: String(localized: "check_domain_sending"), description: getCheckDns(domain: domain), isLoading: isCheckingDomainSending) {
                        isCheckingDomainSending = true
                        Task {
                            await checkDomainSending(domain: domain)
                        }
                    }

                    AddySection(title: String(localized: "check_dns"), description: String(localized: "check_dns_desc"), leadingSystemimage: nil, trailingSystemimage: nil) {
                        openURL(URL(string: "\(AddyIo.API_BASE_URL)/domains")!)
                    }

                } header: {
                    Text(String(localized: "actions"))
                }.textCase(nil)

                Section {
                    AddySectionButton(title: String(localized: "delete_domain"), description: String(localized: "delete_domain_desc"),
                                      leadingSystemimage: "trash", colorAccent: .softRed, isLoading: isDeletingDomain)
                    {
                        activeAlert = .deleteDomain
                        showAlert = true
                    }
                }

            }.disabled(isDeletingDomain)
                .refreshable {
                    await getDomain(domainId: self.domainId)
                }
                .sheet(isPresented: $isPresentingEditDomainDescriptionBottomSheet) {
                    NavigationStack {
                        EditDomainDescriptionBottomSheet(domainId: domain.id, description: domain.description ?? "") { domain in
                            self.domain = domain
                            isPresentingEditDomainDescriptionBottomSheet = false

                            // This changes the last updated time of the domain which is being shown in the list in the domainsView.
                            // So we update the list when coming back
                            shouldReloadDataInParent = true
                        }
                    }
                    .presentationDetents([.medium, .large])
                }
                .sheet(isPresented: $isPresentingEditDomainFromNameBottomSheet) {
                    NavigationStack {
                        EditDomainFromNameBottomSheet(domainId: domain.id, domain: domain.domain, fromName: domain.from_name) { domain in
                            self.domain = domain
                            isPresentingEditDomainFromNameBottomSheet = false

                            // This changes the last updated time of the domain which is being shown in the list in the domainsView.
                            // So we update the list when coming back
                            shouldReloadDataInParent = true
                        }
                    }
                    .presentationDetents([.medium, .large])
                }
                .sheet(isPresented: $isPresentingEditDomainAutoCreateRegexBottomSheet) {
                    NavigationStack {
                        EditDomainAutoCreateRegexBottomSheet(domainId: domain.id, domain: domain.domain, autoCreateRegex: domain.auto_create_regex) { domain in
                            self.domain = domain
                            isPresentingEditDomainAutoCreateRegexBottomSheet = false

                            // This changes the last updated time of the domain which is being shown in the list in the domainsView.
                            // So we update the list when coming back
                            shouldReloadDataInParent = true
                        }
                    }
                    .presentationDetents([.medium, .large])
                }
                .sheet(isPresented: $isPresentingEditDomainRecipientsBottomSheet) {
                    NavigationStack {
                        EditDomainRecipientsBottomSheet(domainId: domain.id, selectedRecipientId: domain.default_recipient?.id) { domain in
                            self.domain = domain
                            isPresentingEditDomainRecipientsBottomSheet = false

                            // This changes the last updated time of the domain which is being shown in the list in the domainsView.
                            // So we update the list when coming back
                            shouldReloadDataInParent = true
                        }
                    }.presentationDetents([.medium, .large])
                }

                .alert(isPresented: $showAlert) {
                    switch activeAlert {
                    case .deleteDomain:
                        return Alert(title: Text(String(localized: "delete_domain")), message: Text(String(localized: "delete_domain_confirmation_desc")), primaryButton: .destructive(Text(String(localized: "delete"))) {
                            isDeletingDomain = true

                            Task {
                                await deleteDomain(domain: domain)
                            }
                        }, secondaryButton: .cancel())
                    case .error:
                        return Alert(
                            title: Text(errorAlertTitle),
                            message: Text(errorAlertMessage)
                        )
                    case .info:
                        return Alert(
                            title: Text(infoAlertTitle),
                            message: Text(infoAlertMessage)
                        )
                    }
                }

        } else {
            VStack {
                if let errorText = errorText {
                    ContentUnavailableView {
                        Label(String(localized: "error_obtaining_domain"), systemImage: "questionmark")
                    } description: {
                        Text(errorText)
                    }.onAppear {
                        HapticHelper.playHapticFeedback(hapticType: .error)
                    }
                } else {
                    VStack(spacing: 20) {
                        LottieView(animation: .named("gray_ic_loading_logo.shapeshifter"))
                            .playbackMode(.playing(.toProgress(1, loopMode: .loop)))
                            .animationSpeed(Double(2))
                            .frame(maxHeight: 128)
                            .opacity(0.5)
                    }
                }
            }.task {
                await getDomain(domainId: self.domainId)
            }
        }
        }
        .navigationTitle(domainDomain)
        .navigationBarTitleDisplayMode(horizontalSizeClass == .regular ? .automatic : .inline)
    }

    init(domainId: String, domainDomain: String, shouldReloadDataInParent: Binding<Bool>) {
        self.domainId = domainId
        self.domainDomain = domainDomain
        _shouldReloadDataInParent = shouldReloadDataInParent
    }

    private func getDefaultRecipient(domain: Domains) -> String {
        if let defaultRecipient = domain.default_recipient {
            return defaultRecipient.email
        } else {
            return String(format: String(localized: "default_recipient_s"), mainViewState.userResourceExtended?.default_recipient_email ?? "")
        }
    }

    private func activateDomain(domain: Domains) async {
        do {
            let activatedDomain = try await DomainRepository.shared.activateDomain(domainId: domain.id)
            isSwitchingActiveState = false
            self.domain = activatedDomain
            isActive = true
        } catch {
            isSwitchingActiveState = false
            isActive = false
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_active", bundle: Bundle(for: SharedData.self))
            errorAlertMessage = error.localizedDescription
        }
    }

    private func deactivateDomain(domain: Domains) async {
        do {
            let result = try await DomainRepository.shared.deactivateDomain(domainId: domain.id)
            isSwitchingActiveState = false
            if result == "204" {
                self.domain?.active = false
                isActive = false
            } else {
                isActive = true
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_edit_active", bundle: Bundle(for: SharedData.self))
                errorAlertMessage = result
            }
        } catch {
            isSwitchingActiveState = false
            isActive = true
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_active", bundle: Bundle(for: SharedData.self))
            errorAlertMessage = error.localizedDescription
        }
    }

    private func enableCatchAll(domain: Domains) async {
        do {
            let enabledDomain = try await DomainRepository.shared.enableCatchAll(domainId: domain.id)
            isSwitchingCatchAllEnabledState = false
            self.domain = enabledDomain
            catchAllEnabled = true
        } catch {
            isSwitchingCatchAllEnabledState = false
            catchAllEnabled = false
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_catch_all")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func disableCatchAll(domain: Domains) async {
        do {
            let result = try await DomainRepository.shared.disableCatchAll(domainId: domain.id)
            isSwitchingCatchAllEnabledState = false
            if result == "204" {
                self.domain?.catch_all = false
                catchAllEnabled = false
            } else {
                catchAllEnabled = true
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_edit_catch_all")
                errorAlertMessage = result
            }
        } catch {
            isSwitchingCatchAllEnabledState = false
            catchAllEnabled = true
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_catch_all")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func shareWithFamily(domain: Domains) async {
        do {
            let updatedDomain = try await DomainRepository.shared.shareWithFamily(domainId: domain.id)
            isSwitchingSharedWithFamilyState = false
            self.domain = updatedDomain
            sharedWithFamilyEnabled = true
        } catch {
            isSwitchingSharedWithFamilyState = false
            sharedWithFamilyEnabled = false
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_share_domain_family")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func stopSharingWithFamily(domain: Domains) async {
        do {
            let result = try await DomainRepository.shared.stopSharingWithFamily(domainId: domain.id)
            isSwitchingSharedWithFamilyState = false
            if result == "204" {
                self.domain?.shared_with_family = false
                sharedWithFamilyEnabled = false
            } else {
                sharedWithFamilyEnabled = true
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_share_domain_family")
                errorAlertMessage = result
            }
        } catch {
            isSwitchingSharedWithFamilyState = false
            sharedWithFamilyEnabled = true
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_share_domain_family")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func enableDefaultAttachedRecipientsOnly(domain: Domains) async {
        do {
            let enabledDomain = try await DomainRepository.shared.defaultAttachedRecipientsOnly(domainId: domain.id)
            isSwitchingDefaultAttachedRecipientsOnlyState = false
            self.domain = enabledDomain
            defaultAttachedRecipientsOnlyEnabled = true
        } catch {
            isSwitchingDefaultAttachedRecipientsOnlyState = false
            defaultAttachedRecipientsOnlyEnabled = false
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_default_attached_recipients_only")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func disableDefaultAttachedRecipientsOnly(domain: Domains) async {
        do {
            let result = try await DomainRepository.shared.stopDefaultAttachedRecipientsOnly(domainId: domain.id)
            isSwitchingDefaultAttachedRecipientsOnlyState = false
            if result == "204" {
                self.domain?.default_attached_recipients_only = false
                defaultAttachedRecipientsOnlyEnabled = false
            } else {
                defaultAttachedRecipientsOnlyEnabled = true
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_edit_default_attached_recipients_only")
                errorAlertMessage = result
            }
        } catch {
            isSwitchingDefaultAttachedRecipientsOnlyState = false
            defaultAttachedRecipientsOnlyEnabled = true
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_default_attached_recipients_only")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func updateUi(aliasesArray: AliasesArray?) {
        if let aliasesArray = aliasesArray {
            let sortedAliasesData = aliasesArray.data.sorted(by: { $0.email < $1.email })

            aliasList = sortedAliasesData.map { alias in
                totalForwarded += alias.emails_forwarded
                totalBlocked += alias.emails_blocked
                totalReplies += alias.emails_replied
                totalSent += alias.emails_sent
                return alias.email
            }
        }
    }

    private func getFromName(domain: Domains) -> String {
        if mainViewState.userResource?.hasUserFreeSubscription() ?? true {
            return String(localized: "feature_not_available_subscription")
        } else {
            // Set description based on alias.from_name and initialize the bottom dialog fragment
            if let fromName = domain.from_name {
                return fromName
            } else {
                return String(localized: "domain_no_from_name")
            }
        }
    }

    private func getAutoCreateRegex(domain: Domains) -> String {
        if mainViewState.userResource?.hasUserFreeSubscription() ?? true {
            return String(localized: "feature_not_available_subscription")
        } else {
            // Set description based on alias.auto_create_regex and initialize the bottom dialog fragment
            if let autoCreateRegex = domain.auto_create_regex {
                return autoCreateRegex
            } else {
                return String(localized: "domain_no_auto_create_regex")
            }
        }
    }

    private func getCheckDns(domain: Domains) -> String {
        if domain.domain_sending_verified_at == nil {
            return String(localized: "check_dns_desc_incorrect")
        } else {
            return String(localized: "check_dns_desc")
        }
    }

    private func checkDomainSending(domain: Domains) async {
        do {
            let response = try await DomainRepository.shared.checkDomainSending(domainId: domain.id)
            isCheckingDomainSending = false
            withAnimation {
                self.domain = response.data
            }
            shouldReloadDataInParent = true
            HapticHelper.playHapticFeedback(hapticType: .tap)
            activeAlert = .info
            infoAlertTitle = String(localized: "check_domain_sending")
            infoAlertMessage = response.message ?? String(localized: "domain_sending_verified")
            showAlert = true
        } catch {
            isCheckingDomainSending = false
            HapticHelper.playHapticFeedback(hapticType: .error)
            activeAlert = .error
            errorAlertTitle = String(localized: "error_checking_domain_sending")
            errorAlertMessage = error.localizedDescription
            showAlert = true
        }
    }

    private func deleteDomain(domain: Domains) async {
        do {
            let result = try await DomainRepository.shared.deleteDomain(domainId: domain.id)
            isDeletingDomain = false
            if result == "204" {
                shouldReloadDataInParent = true
                dismiss()
            } else {
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_deleting_domain")
                errorAlertMessage = result
            }
        } catch {
            isDeletingDomain = false
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_deleting_domain")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func getDomain(domainId: String) async {
        do {
            let domain = try await DomainRepository.shared.getDomain(domainId: domainId)
            withAnimation {
                self.domain = domain
                self.isActive = domain.active
                self.catchAllEnabled = domain.catch_all
                self.sharedWithFamilyEnabled = domain.shared_with_family ?? false
                self.defaultAttachedRecipientsOnlyEnabled = domain.default_attached_recipients_only ?? false
            }

            // Reset total counts
            totalForwarded = 0
            totalBlocked = 0
            totalReplies = 0
            totalSent = 0

            await getAliasesAndAddThemToList(domain: domain)
        } catch {
            withAnimation {
                self.errorText = error.localizedDescription
            }
        }
    }

    private func getAliasesAndAddThemToList(domain: Domains, workingAliasList: AliasesArray? = nil) async {
        let aliasSortFilterRequest = AliasSortFilterRequest(onlyActiveAliases: false, onlyDeletedAliases: false, onlyInactiveAliases: false, onlyWatchedAliases: false, onlyPinnedAliases: false, sort: nil, sortDesc: false, filter: nil, label: nil)
        do {
            let list = try await AliasRepository.shared.getAliases(aliasSortFilterRequest: aliasSortFilterRequest, page: (workingAliasList?.meta?.current_page ?? 0) + 1, size: 100, domain: domainId)
            addAliasesToList(domain: domain, aliasesArray: list, workingAliasListInbound: workingAliasList)
        } catch {
            withAnimation {
                self.errorText = error.localizedDescription
            }
        }
    }

    func addAliasesToList(domain: Domains, aliasesArray: AliasesArray, workingAliasListInbound: AliasesArray? = nil) {
        var workingAliasList = workingAliasListInbound

        // If the aliasList is nil, completely set it
        if workingAliasList == nil {
            workingAliasList = aliasesArray
        } else {
            // If not, update meta, links and append aliases
            workingAliasList?.meta = aliasesArray.meta
            workingAliasList?.links = aliasesArray.links
            workingAliasList?.data.append(contentsOf: aliasesArray.data)
        }

        // It seems that on this view the UI is not updating correctly.
        // Let's try to update the UI on every page load.
        DispatchQueue.main.async {
            self.updateUi(aliasesArray: workingAliasList)
        }

        // Check if there are more aliases to obtain (are there more pages)
        // If so, repeat.
        if (workingAliasList?.meta?.current_page ?? 0) < (workingAliasList?.meta?.last_page ?? 0) {
            Task {
                await getAliasesAndAddThemToList(domain: domain, workingAliasList: workingAliasList)
            }
        }
    }
}

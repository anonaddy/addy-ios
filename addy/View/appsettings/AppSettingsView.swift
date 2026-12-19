//
//  AppSettingsView.swift
//  addy
//
//  Created by Stijn van de Water on 10/06/2024.
//

import addy_shared
import LocalAuthentication
import SwiftUI

struct AppSettingsView: View {
    @EnvironmentObject var mainViewState: MainViewState

    @Environment(\.openURL) var openURL

    @State private var isPresentingUIUXInterfaceBottomSheet: Bool = false
    @State private var storeLogs: Bool = false
    @State private var privacyMode: Bool = false
    @State private var spotlightSearch: Bool = true
    @State private var confirmAliasDeactivation: Bool = false
    @State private var biometricEnabled: Bool = false
    @State private var preferredMailClient: String = ""
    @State private var isPresentingSelectMailClientBottomSheet: Bool = false
    @Binding var horizontalSize: UserInterfaceSizeClass
    @State private var showAlert = false
    @State private var activeAlert: ActiveAlert = .resetApp
    @State private var selectedDestination: SettingsDestination? = nil
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    enum SettingsDestination: Hashable {
        case interface
        case updater
        case features
        case watchkit
        case logs
        case deleteAccount
    }

    enum ActiveAlert {
        case resetAppError, resetApp
    }

    var body: some View {
        #if DEBUG
            let _ = Self._printChanges()
        #endif

        // Prevent having a navstack inside a navstack when the view is openen on a compact level (inside the profilesheet)
        Group {
            if horizontalSize == .regular {
                NavigationSplitView(columnVisibility: UIDevice.current.userInterfaceIdiom == .pad ? .constant(.all) : $columnVisibility) {
                    appSettingsViewBody(isSplitView: true)
                        .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 480)
                        .apply {
                            if UIDevice.current.userInterfaceIdiom == .pad {
                                $0.toolbar(removing: .sidebarToggle)
                            } else {
                                $0
                            }
                        }
                } detail: {
                    NavigationStack {
                        Group {
                            switch selectedDestination {
                            case .interface:
                                UIUXInterfaceBottomSheet(horizontalSize: $horizontalSize, isPresentedInSheet: false)
                            case .updater:
                                AppSettingsUpdateView()
                            case .features:
                                AppSettingsFeaturesView()
                            case .watchkit:
                                AppSettingsWatchKitView()
                            case .logs:
                                LogViewerView(isPresentedInSheet: false)
                            case .deleteAccount:
                                DeleteAccountConfirmationView()
                            case nil:
                                ContentUnavailableView {
                                    Label(String(localized: "no_setting_selected"), systemImage: "gear")
                                } description: {
                                    Text(String(localized: "select_setting_to_view_details"))
                                }
                            }
                        }
                    }
                }
                .navigationSplitViewStyle(.balanced)
            } else {
                appSettingsViewBody(isSplitView: false)
            }
        }
    }

    private func appSettingsViewBody(isSplitView: Bool = false) -> some View {
        List {
            if mainViewState.permissionsRequired || mainViewState.backgroundAppRefreshDenied {
                Section {
                    if mainViewState.permissionsRequired {
                        AddySection(title: String(localized: "permissions_required"), description: String(localized: "notification_permissions_required_desc"), leadingSystemimage: "bell.fill", leadingSystemimageColor: .red) {
                            requestNotificationPermission()
                        }
                    }

                    if mainViewState.backgroundAppRefreshDenied {
                        AddySection(title: String(localized: "permissions_required"), description: String(localized: "background_app_refresh_denied_desc"), leadingSystemimage: "arrow.clockwise.square.fill", leadingSystemimageColor: .red) {
                            requestBackgroundAppRefresh()
                        }
                    }
                } header: {
                    Text(String(localized: "requires_attention"))
                }.textCase(nil)
            }

            Section {
                if isSplitView {
                    Button {
                        selectedDestination = .interface
                    } label: {
                        AddySection(title: String(localized: "interface"), description: String(localized: "interface_desc"), leadingSystemimage: "app.dashed", leadingSystemimageColor: .orange)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedDestination == .interface ? Color.accentColor.opacity(0.15) : nil)
                } else {
                    AddySection(title: String(localized: "interface"), description: String(localized: "interface_desc"), leadingSystemimage: "app.dashed", leadingSystemimageColor: .orange) {
                        isPresentingUIUXInterfaceBottomSheet = true
                    }
                }

                AddySection(
                    title: String(localized: "preferred_email_client"),
                    description: getPreferredClientName(),
                    leadingSystemimage: "envelope.fill",
                    leadingSystemimageColor: .blue,
                    trailingSystemimage: "chevron.right"
                ) {
                    isPresentingSelectMailClientBottomSheet = true
                }
                .onAppear {
                    self.preferredMailClient = MainViewState.shared.settingsManager.getSettingsString(key: .preferredMailClient) ?? ""
                }
                
                if isSplitView {
                    Button {
                        selectedDestination = .updater
                    } label: {
                        AddySection(title: String(localized: "addyio_updater"), description: String(localized: "addyio_updater_desc"), leadingSystemimage: "arrow.down.circle.dotted", leadingSystemimageColor: .blue)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedDestination == .updater ? Color.accentColor.opacity(0.15) : nil)

                    Button {
                        selectedDestination = .features
                    } label: {
                        AddySection(title: String(localized: "features_and_integrations"), description: String(localized: "features_and_integrations_desc"), leadingSystemimage: "star.fill", leadingSystemimageColor: .accentColor)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedDestination == .features ? Color.accentColor.opacity(0.15) : nil)

                    Button {
                        selectedDestination = .watchkit
                    } label: {
                        AddySection(title: String(localized: "addyio_for_watchkit"), description: String(localized: "addyio_for_watchkit_desc"), leadingSystemimage: "applewatch", leadingSystemimageColor: .mint)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedDestination == .watchkit ? Color.accentColor.opacity(0.15) : nil)
                } else {
                    NavigationLink(destination: AppSettingsUpdateView()) {
                        AddySection(title: String(localized: "addyio_updater"), description: String(localized: "addyio_updater_desc"), leadingSystemimage: "arrow.down.circle.dotted", leadingSystemimageColor: .blue)
                    }
                    NavigationLink(destination: AppSettingsFeaturesView()) {
                        AddySection(title: String(localized: "features_and_integrations"), description: String(localized: "features_and_integrations_desc"), leadingSystemimage: "star.fill", leadingSystemimageColor: .accentColor)
                    }
                    NavigationLink(destination: AppSettingsWatchKitView()) {
                        AddySection(title: String(localized: "addyio_for_watchkit"), description: String(localized: "addyio_for_watchkit_desc"), leadingSystemimage: "applewatch", leadingSystemimageColor: .mint)
                    }
                }

                // NOTE: In-app biometric locking should be phased out once the minimum deployment target is bumped to iOS 18+.
                // On iOS 18+, users can natively lock the app via Home Screen long-press ("Require Face ID").
                AddyToggle(isOn: $biometricEnabled, lineLimit: nil, title: String(localized: "security"), description: !LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) ? String(localized: "biometric_error") : String(localized: "security_desc"), leadingSystemimage: "faceid", leadingSystemimageColor: .green).onAppear {
                    self.biometricEnabled = MainViewState.shared.encryptedSettingsManager.getSettingsBool(key: .biometricEnabled)
                }
                .onChange(of: biometricEnabled) {
                    // Only fire when the value is NOT the same as the value already in the model
                    if biometricEnabled != MainViewState.shared.encryptedSettingsManager.getSettingsBool(key: .biometricEnabled) {
                        faceIdAuthentication(shouldEnableBiometrics: biometricEnabled)
                    }
                }
                .disabled(!LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil))

                AddyToggle(isOn: $privacyMode, title: String(localized: "privacy_mode"), description: String(localized: "privacy_mode_desc"), leadingSystemimage: "lock.shield.fill", leadingSystemimageColor: .green).onAppear {
                    self.privacyMode = MainViewState.shared.encryptedSettingsManager.getSettingsBool(key: .privacyMode)
                }
                .onChange(of: privacyMode) {
                    MainViewState.shared.encryptedSettingsManager.putSettingsBool(key: .privacyMode, boolean: privacyMode)

                    if privacyMode {
                        // Clear shortcuts
                        UIApplication.shared.shortcutItems = []
                        // Disable spotlight search and turn off toggle
                        withAnimation {
                            self.spotlightSearch = false
                        }
                        MainViewState.shared.encryptedSettingsManager.putSettingsBool(key: .spotlightSearch, boolean: false)
                        Task {
                            await SpotlightManager.shared.deleteAllIndexedAliases()
                        }
                    } else {
                        if MainViewState.shared.encryptedSettingsManager.getSettingsBool(key: .spotlightSearch, default: true) {
                            Task {
                                await SpotlightManager.shared.syncAllAliases()
                            }
                        }
                    }
                }

                AddyToggle(isOn: $spotlightSearch, title: String(localized: "spotlight_search"), description: String(localized: "spotlight_search_desc"), leadingSystemimage: "magnifyingglass").onAppear {
                    if MainViewState.shared.encryptedSettingsManager.getSettingsBool(key: .privacyMode) {
                        self.spotlightSearch = false
                        MainViewState.shared.encryptedSettingsManager.putSettingsBool(key: .spotlightSearch, boolean: false)
                    } else {
                        self.spotlightSearch = MainViewState.shared.encryptedSettingsManager.getSettingsBool(key: .spotlightSearch, default: true)
                    }
                }
                .onChange(of: spotlightSearch) {
                    MainViewState.shared.encryptedSettingsManager.putSettingsBool(key: .spotlightSearch, boolean: spotlightSearch)
                    if !spotlightSearch {
                        Task {
                            await SpotlightManager.shared.deleteAllIndexedAliases()
                        }
                    } else {
                        Task {
                            await SpotlightManager.shared.syncAllAliases()
                        }
                    }
                }
                .disabled(privacyMode)

                AddyToggle(isOn: $confirmAliasDeactivation, title: String(localized: "confirm_alias_deactivation"), description: String(localized: "confirm_alias_deactivation_desc"), leadingSystemimage: "checkmark.circle", leadingSystemimageColor: .orange)
                    .onAppear {
                        self.confirmAliasDeactivation = MainViewState.shared.settingsManager.getSettingsBool(key: .confirmAliasDeactivation)
                    }
                    .onChange(of: confirmAliasDeactivation) {
                        MainViewState.shared.settingsManager.putSettingsBool(key: .confirmAliasDeactivation, boolean: confirmAliasDeactivation)
                    }

                
            } header: {
                Text(String(localized: "general"))
            }.textCase(nil)

            Section {
                AddyToggle(isOn: $storeLogs, title: String(localized: "store_logs", bundle: Bundle(for: SharedData.self)), description: String(localized: "store_logs_desc"), leadingSystemimage: "exclamationmark.magnifyingglass")
                    .onAppear {
                        self.storeLogs = MainViewState.shared.settingsManager.getSettingsBool(key: .storeLogs)
                    }
                    .onChange(of: storeLogs) {
                        MainViewState.shared.settingsManager.putSettingsBool(key: .storeLogs, boolean: storeLogs)
                    }

                if isSplitView {
                    Button {
                        selectedDestination = .logs
                    } label: {
                        AddySection(title: String(localized: "view_store_logs"))
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedDestination == .logs ? Color.accentColor.opacity(0.15) : nil)
                } else {
                    NavigationLink(destination: LogViewerView()) {
                        AddySection(title: String(localized: "view_store_logs"))
                    }
                }

            } header: {
                Text(String(localized: "advanced"))
            }.textCase(nil)

            Section {
                AddySection(title: String(localized: "reset_app_logout"), description: String(localized: "reset_app_desc"), leadingSystemimage: "gobackward", leadingSystemimageColor: .red) {
                    activeAlert = .resetApp
                    showAlert = true
                }

                if isSplitView {
                    Button {
                        selectedDestination = .deleteAccount
                    } label: {
                        AddySection(title: String(localized: "delete_account"), description: String(localized: "delete_account_desc"), leadingSystemimage: "person.fill.badge.minus", leadingSystemimageColor: .red)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedDestination == .deleteAccount ? Color.accentColor.opacity(0.15) : nil)
                } else {
                    NavigationLink(destination: DeleteAccountConfirmationView()) {
                        AddySection(title: String(localized: "delete_account"), description: String(localized: "delete_account_desc"), leadingSystemimage: "person.fill.badge.minus", leadingSystemimageColor: .red)
                    }
                }

            } header: {
                Text(String(localized: "manage_your_data"))
            }.textCase(nil)

            Section {
                AddySection(title: String(localized: "addyio_help"), description: String(localized: "visit_addyio_helps_section"), leadingSystemimage: "questionmark.circle", leadingSystemimageColor: .primaryColorStatic) {
                    openURL(URL(string: "https://addy.io/help?ref=appstore")!)
                }

                AddySection(title: String(localized: "faq"), description: String(localized: "faq_desc"), leadingSystemimage: "bubble.left.and.text.bubble.right", leadingSystemimageColor: .primaryColorStatic) {
                    openURL(URL(string: "https://addy.io/faq?ref=appstore")!)
                }

            } header: {
                Text(String(localized: "app_name"))
            }.textCase(nil)

            Section {
                #if APPSTORE
                    AddySection(title: String(localized: "rate_this_app"), description: String(localized: "rate_this_app_desc"), leadingSystemimage: "star.fill", leadingSystemimageColor: .primaryColorStatic) {
                        openURL(URL(string: "https://apps.apple.com/app/addy-io/id6563138633")!)
                    }
                #endif
                AddySection(title: String(localized: "github_project"), description: String(localized: "github_project_desc"), leadingSystemimage: "swift", leadingSystemimageColor: .primaryColorStatic) {
                    openURL(URL(string: "https://github.com/anonaddy/addy-ios")!)
                }
                AddySection(title: String(localized: "report_an_issue"), description: String(localized: "report_an_issue_desc"), leadingSystemimage: "ladybug.fill", leadingSystemimageColor: .primaryColorStatic) {
                    openURL(URL(string: "https://github.com/anonaddy/addy-ios/issues/new")!)
                }
                AddySection(title: String(localized: "contributors"), description: String(localized: "contributors_list"), leadingSystemimage: "person.2.fill", leadingSystemimageColor: .primaryColorStatic) {}

            } header: {
                Text(String(localized: "about_this_app"))
            } footer: {
                VStack {
                    Spacer()
                    Image("stjin_full_logo").renderingMode(.template).resizable().scaledToFit().frame(maxHeight: 40).grayscale(1).opacity(0.7).onTapGesture {
                        openURL(URL(string: "https://stjin.host")!)
                    }
                    let appVersion = "v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")"

                    Text(String(localized: "crafted_with_love_and_privacy", bundle: Bundle(for: SharedData.self)))
                        .multilineTextAlignment(.center)
                        .font(.system(size: 14))
                        .frame(maxWidth: .infinity)
                    Text(appVersion)
                        .multilineTextAlignment(.center)
                        .font(.system(size: 16))
                        .frame(maxWidth: .infinity)
                }

            }.textCase(nil)
        }
        .navigationTitle(String(localized: "settings", bundle: Bundle(for: SharedData.self)))
        .navigationBarTitleDisplayMode(horizontalSize == .regular ? .inline : .automatic)
        .toolbar {
            if horizontalSize == .regular {
                ToolbarItem(placement: .topBarLeading) {
                    ProfilePicture().environmentObject(mainViewState)
                }

                if #available(iOS 26.0, *) {
                    ToolbarSpacer(placement: .topBarLeading)
                }

                ToolbarItem(placement: .topBarLeading) {
                    AccountNotificationsIcon().environmentObject(mainViewState)
                }
            }
        }
        .alert(isPresented: $showAlert, content: {
            switch activeAlert {
            case .resetAppError:
                return Alert(title: Text(String(localized: "reset_app", bundle: Bundle(for: SharedData.self))), message: Text(String(localized: "reset_app_logout_failure")), primaryButton: .default(Text(String(localized: "reset_app_anyways"))), secondaryButton: .cancel())
            case .resetApp:
                return Alert(title: Text(String(localized: "reset_app", bundle: Bundle(for: SharedData.self))), message: Text(String(localized: "reset_app_confirmation_desc")), primaryButton: .destructive(Text(String(localized: "reset_app", bundle: Bundle(for: SharedData.self)))) {
                    Task {
                        await logoutAndReset()
                    }
                }, secondaryButton: .cancel())
            }

        })
        .sheet(isPresented: $isPresentingUIUXInterfaceBottomSheet, content: {
            NavigationStack {
                UIUXInterfaceBottomSheet(horizontalSize: $horizontalSize)
            }
            .presentationDetents([.medium, .large])
        })
        .sheet(isPresented: $isPresentingSelectMailClientBottomSheet) {
            NavigationStack {
                SelectMailClientBottomSheet(isSettingsMode: true) { _ in
                    self.preferredMailClient = MainViewState.shared.settingsManager.getSettingsString(key: .preferredMailClient) ?? ""
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    func logoutAndReset() async {
        do {
            if let statusCode = try await UserRepository.shared.logout() {
                if statusCode == 204 {
                    DispatchQueue.main.async {
                        mainViewState.isPresentingProfileBottomSheet = false
                        SettingsManager(encrypted: true).clearSettingsAndCloseApp()
                    }
                } else {
                    activeAlert = .resetAppError
                    showAlert = true
                }
            }
        } catch {
            activeAlert = .resetAppError
            showAlert = true
        }
    }

    func faceIdAuthentication(shouldEnableBiometrics: Bool) {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            let reason = String(localized: "authentication_reason")
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, _ in
                DispatchQueue.main.async {
                    if success {
                        // Also unlock the app to prevent the app from immediately locking
                        MainViewState.shared.isUnlocked = true
                        MainViewState.shared.encryptedSettingsManager.putSettingsBool(key: .biometricEnabled, boolean: shouldEnableBiometrics)
                    } else {
                        biometricEnabled = !shouldEnableBiometrics
                    }
                }
            }
        }
    }

    func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            if granted {
                // print("Permission granted for local notifications")
            } else {
                DispatchQueue.main.async {
                    if let appSettings = URL(string: UIApplication.openSettingsURLString), UIApplication.shared.canOpenURL(appSettings) {
                        UIApplication.shared.open(appSettings)
                    }
                }
            }
        }
    }

    private func getPreferredClientName() -> String {
        let scheme = preferredMailClient
        if scheme.isEmpty {
            return String(localized: "always_ask")
        }
        if scheme == ThirdPartyMailClient.systemDefault.URLScheme {
            return ThirdPartyMailClient.systemDefault.name
        }
        if let client = ThirdPartyMailClient.clients.first(where: { $0.URLScheme == scheme }) {
            return client.name
        }
        return String(localized: "always_ask")
    }

    func requestBackgroundAppRefresh() {
        if let appSettings = URL(string: UIApplication.openSettingsURLString), UIApplication.shared.canOpenURL(appSettings) {
            UIApplication.shared.open(appSettings)
        }
    }
}

#Preview {
    AppSettingsView(horizontalSize: .constant(.regular))
        .environmentObject(MainViewState.shared)
}

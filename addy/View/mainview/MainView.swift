import addy_shared
import LocalAuthentication
import SwiftUI

struct MainView: View {
    @EnvironmentObject var mainViewState: MainViewState
    @EnvironmentObject var connectivity: iOSConnectivityManager

    @StateObject private var aliasesViewState = AliasesViewState.shared // Needs to be shared so that filters can be applied from other views

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var pendingURLFromShareViewController: IdentifiableURL?
    @State private var apiTokenExpiryText = ""
    @State private var subscriptionExpiryText = ""
    @State private var certificateExpiryText = ""
    @State private var isShowingAddApiSheet = false
    @State private var isShowingChangelogSheet = false
    @State private var showBiometricsAlert = false
    @State private var lastGeneralRefresh = Date.now
    @State private var isAuthenticating = false

    // NOTE: In-app biometric locking should be phased out once the project's minimum deployment target is bumped to iOS 18+.
    // iOS 18+ provides system-level "Require Face ID" via long-press on the app icon on the Home Screen, which natively
    // manages authentication, app switcher obscuring, and notification privacy without in-app lifecycle edge cases.
    private var shouldShowLockedView: Bool {
        mainViewState.encryptedSettingsManager.getSettingsBool(key: .biometricEnabled) && !mainViewState.isUnlocked
    }

    private var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad || (horizontalSizeClass == .regular && verticalSizeClass == .regular)
    }

    private var tabDestinations: [Destination] {
        isPad ? Destination.otherCases : Destination.iPhoneCases
    }

    private var effectiveHorizontalSize: UserInterfaceSizeClass {
        isPad ? (horizontalSizeClass ?? .regular) : .compact
    }

    private enum AlertType: Identifiable {
        case apiExpiration, subscriptionExpiration, certificateExpiration
        var id: Self {
            self
        }
    }

    private var alertBinding: Binding<AlertType?> {
        Binding(
            get: {
                if mainViewState.showApiExpirationWarning { return .apiExpiration }
                if mainViewState.showSubscriptionExpirationWarning { return .subscriptionExpiration }
                if mainViewState.showCertificateExpirationWarning { return .certificateExpiration }
                return nil
            },
            set: { newValue in
                if newValue == nil {
                    mainViewState.showApiExpirationWarning = false
                    mainViewState.showSubscriptionExpirationWarning = false
                    mainViewState.showCertificateExpirationWarning = false
                }
            }
        )
    }

    var body: some View {
        #if DEBUG
            let _ = Self._printChanges()
        #endif

        Group {
            if shouldShowLockedView {
                lockedView
            } else if mainViewState.userResourceData == nil || mainViewState.userResourceExtendedData == nil {
                SplashView()
            } else {
                contentView
            }
        }
        // Makes sure the env obj is available to all the child views
        .environmentObject(mainViewState)
        .environmentObject(aliasesViewState)
        .onChange(of: scenePhase, handleScenePhaseChange)
        .task(performInitialTasks)
    }

    private var lockedView: some View {
        NavigationStack {
            ContentUnavailableView {
                Label(String(localized: "addyio_locked"), systemImage: "lock.fill")
            } description: {
                VStack(spacing: 8) {
                    Text(String(localized: "addyio_locked_desc"))
                    Text(String(localized: "biometric_lock_deprecation_notice"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
            } actions: {
                Button(String(localized: "unlock")) { authenticate() }
            }
            .navigationTitle(String(localized: "addyio_locked"))
            .alert(String(localized: "authentication_splash_error_unavailable"), isPresented: $showBiometricsAlert) {
                Button(String(localized: "try_again", bundle: Bundle(for: SharedData.self))) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { authenticate() }
                }
                Button(String(localized: "reset_app", bundle: Bundle(for: SharedData.self)), role: .destructive) {
                    SettingsManager(encrypted: true).clearSettingsAndCloseApp()
                }
            }
        }.onAppear {
            authenticate()
        }
    }

    private var contentView: some View {
        Group {
            TabView(selection: $mainViewState.selectedTab) {
                ForEach(tabDestinations, id: \.self) { destination in
                    tabItem(for: destination, sizeClass: effectiveHorizontalSize)
                }
            }
            .apply {
                if isPad {
                    if #available(iOS 26.0, *) {
                        $0.tabViewStyle(.sidebarAdaptable)
                            .defaultAdaptableTabBarPlacement(.sidebar)
                            .tabBarMinimizeBehavior(.onScrollDown)
                    } else if #available(iOS 18.0, *) {
                        $0.tabViewStyle(.sidebarAdaptable)
                            .defaultAdaptableTabBarPlacement(.sidebar)
                    } else {
                        $0.tabViewStyle(.automatic)
                    }
                } else {
                    if #available(iOS 26.0, *) {
                        $0.tabViewStyle(.automatic).tabBarMinimizeBehavior(.onScrollDown)
                    } else {
                        $0.tabViewStyle(.automatic)
                    }
                }
            }
        }
        .onOpenURL(perform: handleURL)
        .onAppear(perform: handleOnAppear)
        .alert(item: alertBinding) { alertType in
            switch alertType {
            case .apiExpiration:
                return Alert(
                    title: Text(String(localized: "api_token_about_to_expire")),
                    message: Text(apiTokenExpiryText.isEmpty ? String(localized: "api_token_about_to_expire_desc_unknown_expiry_date") : String(format: String(localized: "api_token_about_to_expire_desc"), apiTokenExpiryText)),
                    primaryButton: .default(Text(String(localized: "api_token_about_to_expire_option_1"))) {
                        isShowingAddApiSheet = true
                        mainViewState.showApiExpirationWarning = false
                    },
                    secondaryButton: .cancel(Text(String(localized: "dismiss"))) {
                        mainViewState.showApiExpirationWarning = false
                    }
                )
            case .subscriptionExpiration:
                return Alert(
                    title: Text(String(localized: "subscription_about_to_expire")),
                    message: Text(String(format: String(localized: "subscription_about_to_expire_desc"), subscriptionExpiryText)),
                    primaryButton: .default(Text(String(localized: "manage"))) {
                        mainViewState.isPresentingProfileBottomSheet = true
                        mainViewState.profileBottomSheetAction = .subscription
                    },
                    secondaryButton: .cancel(Text(String(localized: "dismiss"))) {
                        mainViewState.showSubscriptionExpirationWarning = false
                    }
                )
            case .certificateExpiration:
                return Alert(
                    title: Text(String(localized: "certificate_about_to_expire")),
                    message: Text(certificateExpiryText.isEmpty ? String(localized: "certificate_expiry_date_unknown") : String(format: String(localized: "certificate_about_to_expire_desc"), certificateExpiryText)),
                    primaryButton: .default(Text(String(localized: "certificate_about_to_expire_option_1"))) {
                        isShowingAddApiSheet = true
                        mainViewState.showCertificateExpirationWarning = false
                    },
                    secondaryButton: .cancel(Text(String(localized: "dismiss"))) {
                        mainViewState.showCertificateExpirationWarning = false
                    }
                )
            }
        }
        .sheet(isPresented: $connectivity.showSetupSheet) {
            NavigationStack {
                AddyWatchKitSetupBottomSheet()
                    .environmentObject(connectivity)
                    .environmentObject(mainViewState)
            }.presentationDetents([.medium])
        }
        .sheet(isPresented: $isShowingAddApiSheet) {
            NavigationStack {
                AddApiBottomSheet(apiBaseUrl: mainViewState.encryptedSettingsManager.getSettingsString(key: .baseUrl), addKey: addKey(apiKey:_:p12:p12Password:))
                    .environmentObject(mainViewState)
            }
            .presentationDetents([.large])
        }
        .sheet(item: $pendingURLFromShareViewController) { identifiableURL in
            NavigationStack {
                ShareViewControllerPendingUrlView(pendingURLFromShareViewController: identifiableURL)
            }
            .presentationDetents([.fraction(0.3)])
        }
        .sheet(isPresented: $mainViewState.isPresentingProfileBottomSheet) {
            ProfileBottomSheet(
                onNavigate: { mainViewState.isPresentingProfileBottomSheet = false; mainViewState.selectedTab = $0 },
                isPresentingProfileBottomSheet: $mainViewState.isPresentingProfileBottomSheet,
                horizontalSize: effectiveHorizontalSize
            )
            .environmentObject(mainViewState)
            .interactiveDismissDisabled()
            .presentationDetents([.large])
        }
        .sheet(isPresented: $mainViewState.isPresentingFailedDeliveriesSheet) {
            NavigationStack {
                FailedDeliveriesView(horizontalSize: effectiveHorizontalSize)
            }
            .presentationDetents([.large])
        }
        .sheet(isPresented: $mainViewState.isPresentingAccountNotificationsSheet) {
            NavigationStack {
                AccountNotificationsView(horizontalSize: effectiveHorizontalSize)
            }
            .presentationDetents([.large])
        }
        .sheet(isPresented: $mainViewState.isPresentingWatchKitLogsSheet) {
            NavigationStack {
                LogViewerView(showWatchOsLogs: true, isPresentedInSheet: true)
            }
            .presentationDetents([.large])
        }
        .sheet(item: $mainViewState.mailToActionSheetData) { data in
            MailToActionSheet(
                mailToActionSheetData: data,
                openedThroughShareSheet: false,
                returnToApp: { mainViewState.showAliasWithId = $0; mainViewState.selectedTab = .aliases; mainViewState.mailToActionSheetData = nil },
                close: { mainViewState.mailToActionSheetData = nil },
                openMailToShareSheet: { UIApplication.shared.open($0, options: [:]) { _ in mainViewState.mailToActionSheetData = nil } }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isShowingChangelogSheet) {
            NavigationStack { ChangelogBottomSheet() }
                .presentationDetents([.medium, .large])
        }
    }

    @ViewBuilder
    private func tabItem(for destination: Destination, sizeClass: UserInterfaceSizeClass) -> some View {
        destination.view(horizontalSize: .constant(sizeClass), refreshGeneralData: refreshGeneralData)
            .tag(destination)
            .tabItem { Label(destination.title, systemImage: destination.systemImage) }
            .badge(destination == .failedDeliveries ? mainViewState.newFailedDeliveries ?? 0 : 0)
    }

    private func handleOnAppear() {
        // Also perform BGTask immediately when opening the app
        BackgroundWorkerHelper.backgroundWorker.performRequest { _ in
            // Schedule background tasks after it was executed
            BackgroundWorkerHelper.shared.scheduleAppRefresh()
        }
        checkForChangelog()
        openDefaultPage()
        SettingsManager(encrypted: false).putSettingsInt(
            key: .timesTheAppHasBeenOpened,
            int: SettingsManager(encrypted: false).getSettingsInt(key: .timesTheAppHasBeenOpened) + 1
        )

        #if DEBUG
            print("App has been opened \(SettingsManager(encrypted: false).getSettingsInt(key: .timesTheAppHasBeenOpened)) times")
        #endif
    }

    private func performInitialTasks() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await checkForUpdates() }
            group.addTask { await checkTokenExpiry() }
            group.addTask { await checkForCertificateExpiration() }
            group.addTask { await checkForSubscriptionExpiration() }
            group.addTask { await checkForNewFailedDeliveries() }
            group.addTask { await checkForNewAccountNotifications() }
        }
    }

    private func handleScenePhaseChange(oldPhase _: ScenePhase, newPhase: ScenePhase) {
        switch newPhase {
        case .background:
            // User closed the app to background, lock the app (only if neccessary of course)
            if mainViewState.encryptedSettingsManager.getSettingsBool(key: .biometricEnabled) {
                mainViewState.isUnlocked = false
            }
        case .active:
            // User opens the app and the app is not unlocked: trigger biometric prompt automatically
            if shouldShowLockedView {
                authenticate()
            }

            if mainViewState.aliasToDisable != nil {
                mainViewState.selectedTab = .aliases
            }
            checkForPendingURLFromShareViewController()

            // Check this every time the app is come to foreground
            checkForAlerts()

            // Reset badge number
            UNUserNotificationCenter.current().setBadgeCount(0) { error in
                if let error = error {
                    LoggingHelper().addLog(importance: .critical, error: "Cannot set badge to 0", method: "MainView.newPhase", extra: error.localizedDescription)
                }
            }
            if lastGeneralRefresh.timeIntervalSinceNow < -300 {
                // -300 seconds is 5 minutes
                // print("More than 5 minutes have passed since the last general refresh.")
                // Refresh general data when coming back from the background to the foreground

                refreshGeneralData()
            }
        default:
            break
        }
    }

    private func handleURL(url: URL) {
        mainViewState.handleIncomingURL(url)
    }

    private func checkForChangelog() {
        let currentVersionCode = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String).flatMap(Int.init) ?? 0
        if SettingsManager(encrypted: false).getSettingsInt(key: .versionCode) < currentVersionCode {
            isShowingChangelogSheet = true
            SettingsManager(encrypted: false).putSettingsInt(key: .versionCode, int: currentVersionCode)
        }
    }

    private func openDefaultPage() {
        // Do not override if an incoming shortcut, spotlight activity, or deep link is pending
        guard !mainViewState.showAddAliasBottomSheet,
              mainViewState.showAliasWithId == nil,
              mainViewState.aliasToDisable == nil,
              mainViewState.mailToActionSheetData == nil,
              mainViewState.blockActionRequest == nil,
              mainViewState.selectedTab == .home else {
            return
        }

        // Check if the value exists in the array, default (but dont reset) to home if not (this could occur if eg. a tablet backup (which has more options) gets restored on mobile)
        // Don't reset the value as this app could be opened in splitscreen, we don't want to reset the value then.

        let destinations = tabDestinations
        let startupPage = SettingsManager(encrypted: false).getSettingsString(key: .startupPage) ?? "home"
        if let destination = destinations.first(where: { $0.value == startupPage }) {
            mainViewState.selectedTab = destination
        }
    }

    private func checkForSubscriptionExpiration() async {
        // Only check on hosted instance
        guard AddyIo.isUsingHostedInstance() else { return }
        do {
            let user = try await UserRepository.shared.getUserResource()
            if let subscriptionEndsAt = user.subscription_ends_at {
                let expiryDate = try DateTimeUtils.convertStringToLocalTimeZoneDate(subscriptionEndsAt)
                let currentDate = Date()
                if let deadlineDate = Calendar.current.date(byAdding: .day, value: -7, to: expiryDate), currentDate > deadlineDate {
                    // The current date is suddenly after the deadline date. It will expire within 7 days
                    // Show the subscription is about to expire card
                    subscriptionExpiryText = expiryDate.futureDateDisplay()
                    mainViewState.showSubscriptionExpirationWarning = true
                }
            }
            // If expires_at is null it will never expire
        } catch {
            LoggingHelper().addLog(importance: .critical, error: "Could not parse subscriptionEndsAt", method: "checkForSubscriptionExpiration", extra: error.localizedDescription)
        }
    }

    private func checkForPendingURLFromShareViewController() {
        // Check if there are pendingURLFromShareViewController
        if let urlString = SettingsManager(encrypted: true).getSettingsString(key: .pendingURLFromShareViewController), let url = URL(string: urlString) {
            // eg. addyio://alias/\(aliasId)" (from ShareViewController)
            if urlString.starts(with: "addyio://") {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            } else {
                pendingURLFromShareViewController = IdentifiableURL(url: url)
            }

            // Remove to prevent any future references
            SettingsManager(encrypted: true).removeSetting(key: .pendingURLFromShareViewController)
        }
    }

    private func checkForCertificateExpiration() async {
        guard let p12 = mainViewState.encryptedSettingsManager.getSettingsData(key: .p12) else { return }
        let p12Password = mainViewState.encryptedSettingsManager.getSettingsString(key: .p12Password)
        guard let expiryDate = APIClient(p12: p12, p12Password: p12Password).getCertificateExpirationDate() else { return }
        let currentDate = Date()
        if let deadlineDate = Calendar.current.date(byAdding: .day, value: -5, to: expiryDate), currentDate > deadlineDate {
            certificateExpiryText = expiryDate.futureDateDisplay()
            mainViewState.showCertificateExpirationWarning = true
        }
    }

    private func checkTokenExpiry() async {
        do {
            let apiTokenDetails = try await UserRepository.shared.getApiTokenDetails()
            if let expiresAt = apiTokenDetails.expires_at {
                let expiryDate = try DateTimeUtils.convertStringToLocalTimeZoneDate(expiresAt)
                let currentDate = Date()
                if let deadlineDate = Calendar.current.date(byAdding: .day, value: -5, to: expiryDate), currentDate > deadlineDate {
                    // The current date is suddenly after the deadline date. It will expire within 5 days
                    // Show the api is about to expire alert
                    apiTokenExpiryText = expiryDate.futureDateDisplay()
                    mainViewState.showApiExpirationWarning = true
                }
            }
        } catch {
            LoggingHelper().addLog(importance: .critical, error: "Could not parse expiresAt", method: "checkTokenExpiry", extra: error.localizedDescription)
        }
    }

    private func checkForNewFailedDeliveries() async {
        do {
            let result = try await FailedDeliveriesRepository.shared.getFailedDeliveries()
            let previousFailedDeliveryId = mainViewState.encryptedSettingsManager.getSettingsString(key: .backgroundServiceCacheFailedDeliveriesLatestId)

            if let currentId = result.data.first?.id, !currentId.isEmpty {
                if previousFailedDeliveryId == nil || previousFailedDeliveryId == "" {
                    let totalCount = result.meta?.total ?? result.data.count
                    withAnimation { mainViewState.newFailedDeliveries = totalCount }
                } else if let previousId = previousFailedDeliveryId, currentId != previousId {
                    var newDeliveriesCount = 0
                    for delivery in result.data {
                        if delivery.id == previousId { break }
                        newDeliveriesCount += 1
                    }

                    if newDeliveriesCount <= 0 {
                        newDeliveriesCount = 1
                    }

                    withAnimation { mainViewState.newFailedDeliveries = newDeliveriesCount }
                }
            }
        } catch {
            // Error will be logged when user has enabled this
        }
    }

    private func checkForNewAccountNotifications() async {
        do {
            let result = try await AppMaintenanceRepository.shared.getAllAccountNotifications()
            let filteredCount = AppMaintenanceRepository.shared.filterAccountNotificationsForCount(result.data).count
            let currentCount = mainViewState.encryptedSettingsManager.getSettingsInt(key: .backgroundServiceCacheAccountNotificationsCount)
            if filteredCount > currentCount {
                withAnimation { mainViewState.newAccountNotifications = filteredCount - currentCount }
            }
        } catch {
            // Error will be logged when user has enabled this
        }
    }

    private func authenticate() {
        guard !isAuthenticating else { return }
        let context = LAContext()
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) {
            isAuthenticating = true
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: String(localized: "addyio_locked")) { success, _ in
                DispatchQueue.main.async {
                    self.isAuthenticating = false
                    withAnimation { mainViewState.isUnlocked = success }
                }
            }
        } else {
            showBiometricsAlert = true
        }
    }

    private func addKey(apiKey: String, _: String, p12: Data?, p12Password: String?) {
        mainViewState.encryptedSettingsManager.putSettingsString(key: .apiKey, string: apiKey)
        mainViewState.encryptedSettingsManager.putSettingsData(key: .p12, data: p12)
        if let p12Password = p12Password {
            mainViewState.encryptedSettingsManager.putSettingsString(key: .p12Password, string: p12Password)
        }
        isShowingAddApiSheet = false
    }

    private func refreshGeneralData() {
        Task {
            await withTaskGroup(of: Void.self) { group in
                group.addTask { await checkForUpdates() }
                group.addTask { await checkForCertificateExpiration() }
                group.addTask { await checkForSubscriptionExpiration() }
                group.addTask { await checkForNewFailedDeliveries() }
                group.addTask { await checkForNewAccountNotifications() }
                group.addTask { await checkTokenExpiry() }
                group.addTask { await getUserResource() }
            }
            lastGeneralRefresh = Date.now
        }
    }

    private func getUserResource() async {
        do {
            let userResource = try await UserRepository.shared.getUserResource()
            mainViewState.userResource = userResource
        } catch {
            print("Failed to get user resource: \(error)")
        }
    }

    private func checkForUpdates() async {
        guard mainViewState.settingsManager.getSettingsBool(key: .notifyUpdates) else { return }
        do {
            let result = try await Updater().isUpdateAvailable()
            withAnimation { mainViewState.updateAvailable = result.isUpdateAvailable }
        } catch {}
    }

    private func checkForAlerts() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async { mainViewState.permissionsRequired = settings.authorizationStatus != .authorized }
        }
        mainViewState.backgroundAppRefreshDenied = !BackgroundWorkerHelper.shared.checkBackgroundRefreshStatus()
    }
}

enum Destination: Hashable, CaseIterable {
    case home, aliases, recipients, usernames, domains, rules, failedDeliveries, settings, subscription, blocklist

    static var iPhoneCases: [Destination] {
        [.home, .aliases, .recipients]
    }

    static var otherCases: [Destination] {
        [.home, .aliases, .recipients, .usernames, .domains, .rules, .failedDeliveries, .settings]
    }

    var title: LocalizedStringKey {
        switch self {
        case .home: "home"
        case .aliases: "aliases"
        case .recipients: "recipients"
        case .usernames: "usernames"
        case .domains: "domains"
        case .rules: "rules"
        case .failedDeliveries: "failed_deliveries"
        case .settings: "settings"
        case .subscription: "subscription"
        case .blocklist: "manage_blocklist"
        }
    }

    var value: String {
        switch self {
        case .home: return "home"
        case .aliases: return "aliases"
        case .recipients: return "recipients"
        case .usernames: return "usernames"
        case .domains: return "domains"
        case .rules: return "rules"
        case .failedDeliveries: return "failed_deliveries"
        case .settings: return "settings"
        case .subscription: return "subscription"
        case .blocklist: return "blocklist"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .aliases: "at.circle.fill"
        case .recipients: "person.2.fill"
        case .usernames: "person.crop.circle.fill"
        case .domains: "globe"
        case .rules: "checklist"
        case .failedDeliveries: "exclamationmark.triangle.fill"
        case .settings: "gear"
        case .subscription: "creditcard.fill"
        case .blocklist: "nosign"
        }
    }

    func view(horizontalSize: Binding<UserInterfaceSizeClass>, refreshGeneralData: (() -> Void)? = nil) -> some View {
        switch self {
        case .home: AnyView(HomeView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .aliases: AnyView(AliasesView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .recipients: AnyView(RecipientsView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .usernames: AnyView(UsernamesView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .domains: AnyView(DomainsView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .rules: AnyView(RulesView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .failedDeliveries: AnyView(FailedDeliveriesView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        case .settings: AnyView(AppSettingsView(horizontalSize: horizontalSize))
        case .subscription: AnyView(ManageSubscriptionView(shouldHideNavigationBarBackButtonSubscriptionView: .constant(false)))
        case .blocklist: AnyView(BlocklistView(horizontalSize: horizontalSize, onRefreshGeneralData: refreshGeneralData))
        }
    }
}

#Preview {
    MainView().environmentObject(MainViewState())
}

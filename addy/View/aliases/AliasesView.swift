//
//  AliasesView.swift
//  addy
//
//  Created by Stijn van de Water on 08/05/2024.
//

import addy_shared
import StoreKit
import SwiftUI
import UniformTypeIdentifiers

struct AliasesView: View {
    @EnvironmentObject var mainViewState: MainViewState
    @EnvironmentObject var aliasesViewState: AliasesViewState

    @StateObject private var aliasesViewModel = AliasesViewModel()

    @Environment(\.requestReview) private var requestReview

    @Environment(\.scenePhase) var scenePhase

    @State private var isPresentingFilterOptionsAliasBottomSheet = false

    @State private var activeAlert: ActiveAlert = .reachedMaxAliases
    @State private var showAlert: Bool = false
    @State var selectedFilterChip: String = "filter_all_aliases"

    @State private var shouldReloadDataInParent = false

    @State private var aliasInContextMenu: Aliases? = nil
    @State private var aliasToSendMailFrom: Aliases? = nil
    @State private var aliasToSendMailFromCopy: Aliases? = nil

    @State private var errorAlertTitle = ""
    @State private var errorAlertMessage = ""

    @State var filterChips: [AddyChipModel] = []

    @Binding var horizontalSize: UserInterfaceSizeClass

    @State private var copiedToClipboard = false
    @State private var filterApplied = false

    @State private var sendToRecipients: String? = nil
    @State private var isPresentingEmailSelectionDialog: Bool = false

    private var selectedAlias: Aliases? {
        get { aliasesViewState.selectedAlias }
        nonmutating set {
            aliasesViewState.selectedAlias = newValue
            if let val = newValue {
                if aliasesViewState.navigationPath.last != val {
                    aliasesViewState.navigationPath = [val]
                }
            } else {
                if !aliasesViewState.navigationPath.isEmpty {
                    aliasesViewState.navigationPath.removeAll()
                }
            }
        }
    }
    @State private var selectedAliasIds: Set<String> = []
    @State private var isSelectionMode: Bool = false
    @State private var isPresentingBulkActionsSheet: Bool = false
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    enum ActiveAlert {
        case reachedMaxAliases, deactivateAlias, deleteAlias, forgetAlias, forgetAliasConfirmation, restoreAlias, error
    }

    var onRefreshGeneralData: (() -> Void)? = nil

    var body: some View {
        #if DEBUG
            let _ = Self._printChanges()
        #endif
        Group {
            if horizontalSize == .regular {
                NavigationSplitView(columnVisibility: UIDevice.current.userInterfaceIdiom == .pad ? .constant(.all) : $columnVisibility) {
                    aliasesViewBody(isSplitView: true)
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
                        if let alias = selectedAlias {
                            AliasDetailView(aliasId: alias.id, aliasEmail: alias.email, shouldReloadDataInParent: $shouldReloadDataInParent)
                                .environmentObject(mainViewState)
                                .id(alias.id)
                        } else {
                            ContentUnavailableView {
                                Label(String(localized: "no_alias_selected"), systemImage: "at.circle")
                            } description: {
                                Text(String(localized: "select_alias_to_view_details"))
                            }
                        }
                    }
                }
                .navigationSplitViewStyle(.balanced)
            } else {
                NavigationStack(path: $aliasesViewState.navigationPath) {
                    aliasesViewBody(isSplitView: false)
                        .navigationDestination(for: Aliases.self) { alias in
                            AliasDetailView(aliasId: alias.id, aliasEmail: alias.email, shouldReloadDataInParent: $shouldReloadDataInParent)
                                .environmentObject(mainViewState)
                                .id(alias.id)
                        }
                }
            }
        }
        .onChange(of: aliasesViewState.navigationPath) {
            if aliasesViewState.navigationPath.isEmpty {
                aliasesViewState.selectedAlias = nil
            } else {
                aliasesViewState.selectedAlias = aliasesViewState.navigationPath.last
            }
        }
        .onChange(of: horizontalSize) {
            if let alias = aliasesViewState.selectedAlias, aliasesViewState.navigationPath.isEmpty {
                aliasesViewState.navigationPath = [alias]
            }
        }
        .onAppear(perform: {
            loadFilter()

            // Set new filter if set by viewState
            if let applyFilterChip = aliasesViewState.applyFilterChip {
                self.selectedFilterChip = applyFilterChip
                applyFilter(chipId: applyFilterChip) // This will also reload the aliases
                aliasesViewState.applyFilterChip = nil // Prevent the filter from being applied again
                showFilterAppliedAnimation()
            }

            if let aliasList = aliasesViewModel.aliasList {
                if aliasList.data.isEmpty {
                    Task {
                        await aliasesViewModel.getAliases(forceReload: true)
                    }
                }
            } else {
                Task {
                    await aliasesViewModel.getAliases(forceReload: true)
                }
            }

            if let alias = aliasesViewState.selectedAlias, aliasesViewState.navigationPath.isEmpty {
                aliasesViewState.navigationPath = [alias]
            }

            if let showId = mainViewState.showAliasWithId {
                if let found = aliasesViewModel.aliasList?.data.first(where: { $0.id == showId }) {
                    selectedAlias = found
                    mainViewState.showAliasWithId = nil
                }
            }
        })
        .onChange(of: mainViewState.showAliasWithId) {
            if let id = mainViewState.showAliasWithId {
                if let found = aliasesViewModel.aliasList?.data.first(where: { $0.id == id }) {
                    selectedAlias = found
                    mainViewState.showAliasWithId = nil
                }
            }
        }
    }

    private func aliasesViewBody(isSplitView: Bool = false) -> some View {
        List {
            if let aliasList = aliasesViewModel.aliasList {
                Section {
                    if aliasList.data.isEmpty && aliasesViewModel.searchQuery.isEmpty && aliasesViewModel.aliasSortFilterRequest != aliasesViewModel.defaultSortFilterRequest {
                        ContentUnavailableView {
                            Label(String(localized: "no_aliases", bundle: Bundle(for: SharedData.self)), systemImage: "line.3.horizontal.decrease.circle")
                        } description: {
                            Text(String(localized: "no_aliases_desc"))
                        }
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(aliasList.data) { alias in
                            createAliasRow(alias: alias, isSplitView: isSplitView)
                                    .swipeActions {
                                        Button(role: .destructive) {
                                            if let index = aliasList.data.firstIndex(of: alias) {
                                                if alias.deleted_at != nil {
                                                    forgetAlias(at: IndexSet(integer: index))
                                                } else {
                                                    deleteAlias(at: IndexSet(integer: index))
                                                }
                                            }
                                        } label: {
                                            if alias.deleted_at != nil {
                                                Text(String(localized: "forget"))
                                            } else {
                                                Text(String(localized: "delete"))
                                            }
                                        }
                                    }
                            }
                        }

                    } header: {
                        VStack(alignment: .leading, spacing: 24) {
                            if aliasesViewModel.networkError == "" {
                                AddyChipView(chips: $filterChips, selectedChip: $selectedFilterChip, singleLine: true) { onTappedChip in
                                    applyFilter(chipId: onTappedChip.chipId)
                                }.scrollClipDisabled()
                            }
                            HStack(spacing: 6) {
                                if aliasesViewModel.aliasSortFilterRequest != aliasesViewModel.defaultSortFilterRequest {
                                    Text(String(localized: "aliases_filtered"))

                                } else {
                                    Text(String(localized: "aliases"))
                                }

                                if let count = aliasesViewModel.aliasList?.meta?.total, count > 0 {
                                    Text("\(count)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color.secondary.opacity(0.1))
                                        .clipShape(Capsule())
                                }

                                if aliasesViewModel.isLoading {
                                    ProgressView()
                                        .frame(maxHeight: 4)
                                }
                            }
                        }

                    }.textCase(nil)

                    if !aliasesViewModel.hasArrivedAtTheLastPage {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .task {
                                aliasesViewModel.loadMoreContent()
                            }
                    }
                }
            }
            .overlay {
                ToastOverlay(showToast: $copiedToClipboard, text: String(localized: "copied_to_clipboard"))
            }
            .overlay {
                ToastOverlay(showToast: $filterApplied, text: String(localized: "filter_applied"))
            }
            .refreshable {
                // When refreshing aliases also ask the mainView to update general data
                self.onRefreshGeneralData?()
                await self.aliasesViewModel.getAliases(forceReload: true)
                if let selected = selectedAlias {
                    if let updated = aliasesViewModel.aliasList?.data.first(where: { $0.id == selected.id }) {
                        selectedAlias = updated
                    } else if !(aliasesViewModel.aliasList?.data.contains(where: { $0.id == selected.id }) ?? false) {
                        selectedAlias = nil
                    }
                }
            }
            .sheet(isPresented: $isPresentingEmailSelectionDialog) {
                NavigationStack {
                    SelectMailClientBottomSheet { selectedClient in
                        self.onPressSend(client: selectedClient, sendToRecipients: self.sendToRecipients ?? "")
                    }
                }
                .presentationDetents([.medium, .large])
            }

            .alert(isPresented: $showAlert) {
                switch activeAlert {
                case .reachedMaxAliases:
                    return Alert(title: Text(String(localized: "aliaswatcher_max_reached")), message: Text(String(localized: "aliaswatcher_max_reached_desc")), dismissButton: .default(Text(String(localized: "understood", bundle: Bundle(for: SharedData.self)))))
                case .deactivateAlias:
                    return Alert(title: Text(String(localized: "deactivate_alias")), message: Text(String(localized: "deactivate_alias_confirmation_desc")), primaryButton: .destructive(Text(String(localized: "deactivate_alias"))) {
                        if let alias = aliasInContextMenu {
                            Task {
                                await self.deactivateAlias(alias: alias)
                            }
                        }
                    }, secondaryButton: .cancel())
                case .deleteAlias:
                    return Alert(title: Text(String(localized: "delete_alias")), message: Text(String(localized: "delete_alias_confirmation_desc")), primaryButton: .destructive(Text(String(localized: "delete"))) {
                        if let alias = aliasInContextMenu {
                            Task {
                                await self.deleteAlias(alias: alias)
                            }
                        }
                    }, secondaryButton: .cancel {
                        Task {
                            await aliasesViewModel.getAliases(forceReload: true)
                        }
                    })
                case .forgetAlias:
                    return Alert(title: Text(String(localized: "forget_alias")), message: Text(String(localized: "forget_alias_confirmation_desc")), primaryButton: .destructive(Text(String(localized: "forget"))) {
                        self.activeAlert = .forgetAliasConfirmation
                        // Workaround
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            self.showAlert = true
                        }
                    }, secondaryButton: .cancel {
                        Task {
                            await aliasesViewModel.getAliases(forceReload: true)
                        }
                    })
                case .forgetAliasConfirmation:
                    return Alert(title: Text(String(localized: "forget_alias")), message: Text(String(localized: "forget_alias_are_you_sure_confirmation_desc")), primaryButton: .destructive(Text(String(localized: "forget"))) {
                        if let alias = aliasInContextMenu {
                            Task {
                                await self.forgetAlias(alias: alias)
                            }
                        }
                    }, secondaryButton: .cancel {
                        Task {
                            await aliasesViewModel.getAliases(forceReload: true)
                        }
                    })
                case .restoreAlias:
                    return Alert(title: Text(String(localized: "restore_alias")), message: Text(String(localized: "restore_alias_confirmation_desc")), primaryButton: .default(Text(String(localized: "restore"))) {
                        if let alias = aliasInContextMenu {
                            Task {
                                await self.restoreAlias(alias: alias)
                            }
                        }
                    }, secondaryButton: .cancel {
                        Task {
                            await aliasesViewModel.getAliases(forceReload: true)
                        }
                    })
                case .error:
                    return Alert(
                        title: Text(errorAlertTitle),
                        message: Text(errorAlertMessage)
                    )
                }
            }
            .overlay(Group {
                // If there is an aliasList (aka, if the list is visible)
                if let aliasList = aliasesViewModel.aliasList {
                    // If there is NO data inside the list AND the user has actually tried searching for something
                    if aliasList.data.isEmpty, !aliasesViewModel.searchQuery.isEmpty {
                        // Show the search unavailable screen
                        ContentUnavailableView.search(text: aliasesViewModel.searchQuery)

                        // If there is NO data inside the list AND the user has NOT tried searching for something AND no custom filter is applied
                    } else if aliasList.data.isEmpty, aliasesViewModel.searchQuery.isEmpty, aliasesViewModel.aliasSortFilterRequest == aliasesViewModel.defaultSortFilterRequest {
                        ContentUnavailableView {
                            Label(String(localized: "no_aliases", bundle: Bundle(for: SharedData.self)), systemImage: "at.badge.plus")
                        } description: {
                            Text(String(localized: "no_aliases_desc"))
                        }
                    }
                } else {
                    // If there is NO aliasList (aka, if the list is not visible)

                    // No aliases, check if there is an error
                    if aliasesViewModel.networkError != "" {
                        // Error screen
                        ContentUnavailableView {
                            Label(String(localized: "something_went_wrong_retrieving_aliases", bundle: Bundle(for: SharedData.self)), systemImage: "wifi.slash")
                        } description: {
                            Text(aliasesViewModel.networkError)
                        } actions: {
                            Button(String(localized: "try_again", bundle: Bundle(for: SharedData.self))) {
                                Task {
                                    await aliasesViewModel.getAliases(forceReload: true)
                                }
                            }
                        }
                    } else {
                        // No aliasList and no error. It must still be loading...
                        VStack(alignment: .center, spacing: 0) {
                            Spacer()
                            ContentUnavailableView {
                                Label(String(localized: "obtaining_aliases", bundle: Bundle(for: SharedData.self)), systemImage: "globe")
                            } description: {
                                Text(String(localized: "obtaining_desc", bundle: Bundle(for: SharedData.self)))
                            }

                            ProgressView()
                                .frame(maxWidth: .infinity, maxHeight: 50)
                            Spacer()
                        }
                    }
                }
            })
            .navigationTitle(isSelectionMode ? String.localizedStringWithFormat(NSLocalizedString("multiple_alias_selected", comment: ""), selectedAliasIds.count) : String(localized: "aliases", bundle: Bundle(for: SharedData.self)))
            .navigationBarTitleDisplayMode(horizontalSize == .regular || isSelectionMode ? .inline : .automatic)
            .toolbar {
                if isSelectionMode {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(String(localized: "cancel", bundle: Bundle(for: SharedData.self))) {
                            withAnimation {
                                isSelectionMode = false
                                selectedAliasIds.removeAll()
                            }
                        }
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        HStack(spacing: 12) {
                            Button {
                                if let aliasList = aliasesViewModel.aliasList {
                                    if selectedAliasIds.count == aliasList.data.count {
                                        selectedAliasIds.removeAll()
                                    } else {
                                        let allIds = aliasList.data.prefix(25).map(\.id)
                                        selectedAliasIds = Set(allIds)
                                    }
                                }
                            } label: {
                                Text(selectedAliasIds.count == (aliasesViewModel.aliasList?.data.count ?? 0) ? String(localized: "deselect_all") : String(localized: "select_all"))
                                    .font(.subheadline)
                            }

                            Button {
                                isPresentingBulkActionsSheet = true
                            } label: {
                                Image(systemName: "ellipsis.circle.fill")
                                    .frame(width: 24, height: 24)
                            }
                            .disabled(selectedAliasIds.isEmpty)
                        }
                    }
                } else {
                    ToolbarItem(placement: .topBarLeading) {
                        ProfilePicture().environmentObject(mainViewState)
                    }

                    if #available(iOS 26.0, *) {
                        ToolbarSpacer(placement: .topBarLeading)
                    }

                    if horizontalSize == .compact {
                        ToolbarItem(placement: .topBarLeading) {
                            FailedDeliveriesIcon(horizontalSize: $horizontalSize).environmentObject(mainViewState)
                        }
                    }

                    ToolbarItem(placement: .topBarLeading) {
                        AccountNotificationsIcon().environmentObject(mainViewState)
                    }

                    if #available(iOS 26.0, *) {
                        ToolbarSpacer(.flexible)
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            withAnimation {
                                isSelectionMode = true
                            }
                        } label: {
                            Image(systemName: "checkmark.circle")
                                .frame(width: 24, height: 24)
                        }
                        .disabled(aliasesViewModel.aliasList?.data.isEmpty ?? true)
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: {
                            mainViewState.showAddAliasBottomSheet = true
                        }) {
                            Image(systemName: "plus")
                                .frame(width: 24, height: 24)
                        }
                    }
                }
            }
            .searchable(text: $aliasesViewModel.searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: String(localized: "aliases_search"))
            .onSubmit(of: .search) {
                Task {
                    await aliasesViewModel.searchAliases(searchQuery: aliasesViewModel.searchQuery)
                }
            }
            .autocorrectionDisabled(true)
            .textInputAutocapitalization(.never)
            .navigationDestination(item: $mainViewState.aliasToDisable, destination: { aliasToDisable in
                AliasDetailView(aliasId: aliasToDisable, aliasEmail: nil, shouldReloadDataInParent: nil, shouldDisableAlias: true)
                    .environmentObject(mainViewState)
            })
            .navigationDestination(item: $mainViewState.showAliasWithId, destination: { showAliasWithId in
                AliasDetailView(aliasId: showAliasWithId, aliasEmail: nil, shouldReloadDataInParent: nil)
                    .environmentObject(mainViewState)
            })
            .sheet(isPresented: $isPresentingFilterOptionsAliasBottomSheet) {
                NavigationStack {
                    FilterOptionsAliasBottomSheet(aliasSortFilterRequest: self.aliasesViewModel.aliasSortFilterRequest) { aliasSortFilterRequest in
                        // This will also reload new filter in memory
                        saveFilter(aliasSortFilterRequest: aliasSortFilterRequest)

                        // Hide dialog and refresh aliases
                        isPresentingFilterOptionsAliasBottomSheet = false

                        Task {
                            await aliasesViewModel.getAliases(forceReload: true)
                        }
                    }
                }
                .presentationDetents([.large])
            }
            .sheet(item: $aliasToSendMailFrom) { alias in
                NavigationStack {
                    EditAliasSendMailRecipientBottomSheet(aliasEmail: alias.email, onPressSend: { addresses in
                        self.onPressSend(client: nil, sendToRecipients: addresses)
                    }, onPressCopy: { addresses in
                        self.onPressCopy(sendToRecipients: addresses)
                    })
                }
                .presentationDetents([.large])
            }
            .sheet(isPresented: $isPresentingBulkActionsSheet) {
                NavigationStack {
                    AliasMultipleSelectionBottomSheet(
                        selectedAliases: (aliasesViewModel.aliasList?.data ?? []).filter { selectedAliasIds.contains($0.id) },
                        onDataChanged: {
                            aliasesViewModel.refreshWatchedAliases()
                            Task {
                                await aliasesViewModel.getAliases(forceReload: true)
                            }
                        },
                        onDismissAndClear: {
                            withAnimation {
                                isSelectionMode = false
                                selectedAliasIds.removeAll()
                            }
                            aliasesViewModel.refreshWatchedAliases()
                            Task {
                                await aliasesViewModel.getAliases(forceReload: true)
                            }
                        }
                    )
                }
                .presentationDetents([.large])
            }
            .sheet(isPresented: $mainViewState.showAddAliasBottomSheet) {
                NavigationStack {
                    AddAliasBottomSheet {
                        // Hide dialog and refresh aliases
                        mainViewState.showAddAliasBottomSheet = false
                        showCopiedToClipboardAnimation()

                        Task {
                            await aliasesViewModel.getAliases(forceReload: true)
                        }

                        // User has successfully created an alias, this is usually a sign of a satisfied user, let's ask the user to review the app only after the app has been opened at least 10 times
                        #if APPSTORE
                            if SettingsManager(encrypted: false).getSettingsInt(key: .timesTheAppHasBeenOpened) >= 10 {
                                requestReview()
                            }
                        #endif

                    }.environmentObject(mainViewState)
                }
                .presentationDetents([.large])
            }
            .onChange(of: shouldReloadDataInParent) {
                if shouldReloadDataInParent {
                    aliasesViewModel.refreshWatchedAliases()
                    Task {
                        await aliasesViewModel.getAliases(forceReload: true)
                        if let selected = selectedAlias {
                            if let updated = aliasesViewModel.aliasList?.data.first(where: { $0.id == selected.id }) {
                                selectedAlias = updated
                            } else if !(aliasesViewModel.aliasList?.data.contains(where: { $0.id == selected.id }) ?? false) {
                                selectedAlias = nil
                            }
                        }
                    }
                    self.shouldReloadDataInParent = false
                }
            }
        }

    private func toggleAliasSelection(id: String) {
        HapticHelper.playHapticFeedback(hapticType: .tap)
        withAnimation(.easeInOut(duration: 0.15)) {
            if selectedAliasIds.contains(id) {
                selectedAliasIds.remove(id)
            } else {
                if selectedAliasIds.count < 25 {
                    selectedAliasIds.insert(id)
                } else {
                    HapticHelper.playHapticFeedback(hapticType: .error)
                }
            }
        }
    }

    @ViewBuilder
    private func aliasContextMenuContent(alias: Aliases) -> some View {
        Button {
            UIPasteboard.general.setValue(alias.email, forPasteboardType: UTType.plainText.identifier)
            showCopiedToClipboardAnimation()

        } label: {
            Label(String(localized: "copy_alias"), systemImage: "clipboard")
        }
        Button {
            self.aliasToSendMailFrom = alias
        } label: {
            Label(String(localized: "send_mail"), systemImage: "paperplane")
        }

        if aliasesViewModel.watchedAliasIds.contains(alias.id) {
            Button {
                AliasWatcher().removeAliasToWatch(alias: alias.id)
                aliasesViewModel.refreshWatchedAliases()
                if aliasesViewModel.aliasSortFilterRequest.onlyWatchedAliases {
                    Task {
                        await aliasesViewModel.getAliases(forceReload: true)
                    }
                }
            } label: {
                Label(String(localized: "watch_alias"), image: "ic_watch_alias")
            }
        } else {
            Button {
                if !AliasWatcher().addAliasToWatch(alias: alias.id) {
                    activeAlert = .reachedMaxAliases
                    showAlert = true
                }
                aliasesViewModel.refreshWatchedAliases()
            } label: {
                Label(String(localized: "watch_alias"), image: "ic_watch_alias")
            }
        }

        if alias.pinned {
            Button {
                Task {
                    await unpinAlias(alias: alias)
                }
            } label: {
                Label(String(localized: "unpin_alias", bundle: Bundle(for: SharedData.self)), systemImage: "pin.slash.fill")
            }
        } else {
            Button {
                Task {
                    await pinAlias(alias: alias)
                }
            } label: {
                Label(String(localized: "pin_alias", bundle: Bundle(for: SharedData.self)), systemImage: "pin.fill")
            }
        }
        if alias.deleted_at != nil {
            Button {
                self.aliasInContextMenu = alias
                self.activeAlert = .restoreAlias
                self.showAlert = true
            } label: {
                Label(String(localized: "restore_alias"), systemImage: "arrow.up.trash")
            }

            Button(role: .destructive) {
                self.aliasInContextMenu = alias
                self.activeAlert = .forgetAlias
                self.showAlert = true
            } label: {
                Label(String(localized: "forget_alias"), systemImage: "eraser")
            }
        } else {
            if alias.active {
                Button {
                    if MainViewState.shared.settingsManager.getSettingsBool(key: .confirmAliasDeactivation) {
                        self.aliasInContextMenu = alias
                        self.activeAlert = .deactivateAlias
                        self.showAlert = true
                    } else {
                        Task {
                            await self.deactivateAlias(alias: alias)
                        }
                    }
                } label: {
                    Label(String(localized: "deactivate_alias"), systemImage: "hand.raised")
                }
            } else {
                Button {
                    Task {
                        await self.activateAlias(alias: alias)
                    }
                } label: {
                    Label(String(localized: "activate_alias"), systemImage: "checkmark.circle")
                }
            }

            Button(role: .destructive) {
                self.aliasInContextMenu = alias
                self.activeAlert = .deleteAlias
                self.showAlert = true
            } label: {
                Label(String(localized: "delete_alias"), systemImage: "trash")
            }

            Button(role: .destructive) {
                self.aliasInContextMenu = alias
                self.activeAlert = .forgetAlias
                self.showAlert = true
            } label: {
                Label(String(localized: "forget_alias"), systemImage: "eraser")
            }
        }
    }

    @ViewBuilder
    func createAliasRow(alias: Aliases, isSplitView: Bool = false) -> some View {
        if isSelectionMode {
            Button {
                toggleAliasSelection(id: alias.id)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: selectedAliasIds.contains(alias.id) ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(selectedAliasIds.contains(alias.id) ? .accentColor : .secondary)
                        .font(.title3)

                    AliasRowView(alias: alias, isPreview: false, isWatched: aliasesViewModel.watchedAliasIds.contains(alias.id))
                }
            }
            .tint(.primary)
        } else {
            Button {
                selectedAlias = alias
            } label: {
                AliasRowView(alias: alias, isPreview: false, isWatched: aliasesViewModel.watchedAliasIds.contains(alias.id))
            }
            .buttonStyle(.plain)
            .listRowBackground((isSplitView && selectedAlias?.id == alias.id) ? Color.accentColor.opacity(0.15) : nil)
            .contextMenu {
                aliasContextMenuContent(alias: alias)
            } preview: {
                AliasRowView(alias: alias, isPreview: true, isWatched: aliasesViewModel.watchedAliasIds.contains(alias.id)).onAppear {
                    self.aliasInContextMenu = alias
                }.frame(minWidth: 350, idealWidth: 350, maxWidth: 350, minHeight: 200, idealHeight: 200, maxHeight: 200, alignment: .center)
            }
            .swipeActions(edge: .leading) {
                Button {
                    UIPasteboard.general.setValue(alias.email, forPasteboardType: UTType.plainText.identifier)
                    showCopiedToClipboardAnimation()

                } label: {
                    Label(String(localized: "copy_alias"), systemImage: "clipboard")
                }.tint(Color.accentColor)
                Button {
                    self.aliasToSendMailFrom = alias
                } label: {
                    Label(String(localized: "send_mail"), systemImage: "paperplane")
                }.tint(Color.accentColor.opacity(0.8))
            }
        }
    }

    func showCopiedToClipboardAnimation() {
        withAnimation(.snappy) {
            copiedToClipboard = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.snappy) {
                copiedToClipboard = false
            }
        }
    }

    func showFilterAppliedAnimation() {
        withAnimation(.snappy) {
            filterApplied = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.snappy) {
                filterApplied = false
            }
        }
    }

    func applyFilter(chipId: String) {
        if chipId != "filter_custom" {
            var newFilter = aliasesViewModel.defaultSortFilterRequest
            newFilter.filter = aliasesViewModel.aliasSortFilterRequest.filter

            switch chipId {
            case "filter_pinned_aliases":
                newFilter.onlyPinnedAliases = true
            case "filter_all_aliases":
                break // Keeps defaults
            case "filter_active_aliases":
                newFilter.onlyActiveAliases = true
            case "filter_inactive_aliases":
                newFilter.onlyInactiveAliases = true
            case "filter_deleted_aliases":
                newFilter.onlyDeletedAliases = true
            case "filter_watched_only":
                newFilter.onlyWatchedAliases = true
            default:
                break
            }

            aliasesViewModel.aliasSortFilterRequest = newFilter
        } else {
            isPresentingFilterOptionsAliasBottomSheet = true
            return // Nothing to save yet so let's return
        }

        saveFilter(aliasSortFilterRequest: aliasesViewModel.aliasSortFilterRequest)

        Task {
            await aliasesViewModel.getAliases(forceReload: true)
        }
    }

    func saveFilter(aliasSortFilterRequest: AliasSortFilterRequest) {
        var aliasSortFilterRequestTemp = aliasSortFilterRequest
        aliasSortFilterRequestTemp.filter = nil // Never store the current searchQuery in the app

        let aliasSortFilter = AliasSortFilter(aliasSortFilterRequest: aliasSortFilterRequestTemp)

        // Store a copy of the just received data locally
        let encoder = JSONEncoder()
        if let jsonData = try? encoder.encode(aliasSortFilter),
           let jsonString = String(data: jsonData, encoding: .utf8)
        {
            SettingsManager(encrypted: false).putSettingsString(key: .aliasSortFilter, string: jsonString)
        }

        loadFilter()
    }

    func loadFilter() {
        let aliasSortFilterJson = MainViewState.shared.settingsManager.getSettingsString(key: .aliasSortFilter)
        var aliasSortFilterObject: AliasSortFilter? = nil
        if let json = aliasSortFilterJson {
            aliasSortFilterObject = try? JSONDecoder().decode(AliasSortFilter.self, from: Data(json.utf8))
        }

        if let object = aliasSortFilterObject {
            aliasesViewModel.aliasSortFilterRequest = object.aliasSortFilterRequest
        }

        filterChips = getFilterChips()

        var filterWithoutSearch = aliasesViewModel.aliasSortFilterRequest
        filterWithoutSearch.filter = nil

        var defaultSortFilterRequest = aliasesViewModel.defaultSortFilterRequest
        defaultSortFilterRequest.filter = nil

        withAnimation {
            if filterWithoutSearch.onlyPinnedAliases {
                selectedFilterChip = "filter_pinned_aliases"
            } else if filterWithoutSearch.onlyActiveAliases {
                selectedFilterChip = "filter_active_aliases"
            } else if filterWithoutSearch.onlyInactiveAliases {
                selectedFilterChip = "filter_inactive_aliases"
            } else if filterWithoutSearch.onlyDeletedAliases {
                selectedFilterChip = "filter_deleted_aliases"
            } else if filterWithoutSearch.onlyWatchedAliases {
                selectedFilterChip = "filter_watched_only"
            } else if filterWithoutSearch == defaultSortFilterRequest {
                selectedFilterChip = "filter_all_aliases"
            } else {
                selectedFilterChip = "filter_custom"
            }
        }

        // Always try to restore (re-set) the filter after loading a filter from settings.
        // When a user has entered a keyword and taps one of the quick filter badges, it clears the filter right before storing this filter in settings
        // But after loading always try to get the searchQuery back into the filter so the user can continue searching.

        aliasesViewModel.aliasSortFilterRequest.filter = aliasesViewModel.searchQuery
    }

    private func onPressSend(client: ThirdPartyMailClient? = nil, sendToRecipients: String) {
        // aliasToSendMailFrom will be set to nil when the EditAliasSendMailRecipientBottomSheet gets dismissed, therefore we make a copy of the item and
        // return if both are nil
        guard let alias = aliasToSendMailFrom ?? aliasToSendMailFromCopy else { return }

        if let preferredClient = client ?? ThirdPartyMailClient.getPreferredClient(settingsManager: mainViewState.settingsManager) {
            // Get recipients
            let recipients = AnonAddyUtils.getSendAddress(recipientEmails: sendToRecipients.split(separator: ",").map { String($0) }, alias: alias)

            // Copy the email addresses to clipboard
            UIPasteboard.general.setValue(recipients.joined(separator: ";"), forPasteboardType: UTType.plainText.identifier)
            showCopiedToClipboardAnimation()

            // Prepare mailto URL
            let mailtoURL = preferredClient.composeURL(to: recipients)

            // Open mailto URL
            UIApplication.shared.open(mailtoURL)

            // Set aliasToSendMailFromCopy to nil
            aliasToSendMailFromCopy = nil
        } else {
            isPresentingEmailSelectionDialog = true
            self.sendToRecipients = sendToRecipients
            aliasToSendMailFromCopy = alias
        }
    }

    private func onPressCopy(sendToRecipients: String) {
        // aliasToSendMailFrom will be set to nil when the EditAliasSendMailRecipientBottomSheet gets dismissed, therefore we make a copy of the item and
        // return if both are nil
        guard let alias = aliasToSendMailFrom ?? aliasToSendMailFromCopy else { return }

        // Get recipients
        let recipients = AnonAddyUtils.getSendAddress(recipientEmails: sendToRecipients.split(separator: ",").map { String($0) }, alias: alias)

        // Copy the email addresses to clipboard
        UIPasteboard.general.setValue(recipients.joined(separator: ";"), forPasteboardType: UTType.plainText.identifier)
        showCopiedToClipboardAnimation()

        // Set aliasToSendMailFromCopy to nil
        aliasToSendMailFromCopy = nil

        aliasToSendMailFrom = nil
    }

    private func activateAlias(alias: Aliases) async {
        do {
            _ = try await aliasesViewModel.activateAlias(aliasId: alias.id)
            // Instead of reloading the entire list, mark this alias as active
            if let index = aliasesViewModel.aliasList?.data.firstIndex(where: { $0.id == alias.id }) {
                aliasesViewModel.aliasList?.data[index].active = true

                // If we were only showing inactive aliases, remove it from the list
                if aliasesViewModel.aliasSortFilterRequest.onlyInactiveAliases || aliasesViewModel.aliasSortFilterRequest.onlyDeletedAliases {
                    aliasesViewModel.aliasList?.data.remove(at: index)
                }
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_active", bundle: Bundle(for: SharedData.self))
            errorAlertMessage = error.localizedDescription
        }
    }

    private func deactivateAlias(alias: Aliases) async {
        do {
            let result = try await aliasesViewModel.deactivateAlias(aliasId: alias.id)
            if result == "204" {
                // Instead of reloading the entire list, mark this alias as inactive
                if let index = aliasesViewModel.aliasList?.data.firstIndex(where: { $0.id == alias.id }) {
                    aliasesViewModel.aliasList?.data[index].active = false

                    // If we were only showing active aliases, remove it from the list
                    if aliasesViewModel.aliasSortFilterRequest.onlyActiveAliases {
                        aliasesViewModel.aliasList?.data.remove(at: index)
                    }
                }
            } else {
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_edit_active", bundle: Bundle(for: SharedData.self))
                errorAlertMessage = result
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_active", bundle: Bundle(for: SharedData.self))
            errorAlertMessage = error.localizedDescription
        }
    }

    private func pinAlias(alias: Aliases) async {
        do {
            _ = try await aliasesViewModel.pinAlias(aliasId: alias.id)
            // Instead of reloading the entire list, mark this alias as pinned
            if let index = aliasesViewModel.aliasList?.data.firstIndex(where: { $0.id == alias.id }) {
                aliasesViewModel.aliasList?.data[index].pinned = true
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_pinned", bundle: Bundle(for: SharedData.self))
            errorAlertMessage = error.localizedDescription
        }
    }

    private func unpinAlias(alias: Aliases) async {
        do {
            let result = try await aliasesViewModel.unpinAlias(aliasId: alias.id)
            if result == "204" {
                // Instead of reloading the entire list, mark this alias as unpinned
                if let index = aliasesViewModel.aliasList?.data.firstIndex(where: { $0.id == alias.id }) {
                    aliasesViewModel.aliasList?.data[index].pinned = false

                    // If we were only showing pinned aliases, remove it from the list
                    if aliasesViewModel.aliasSortFilterRequest.onlyPinnedAliases {
                        aliasesViewModel.aliasList?.data.remove(at: index)
                    }
                }
            } else {
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_edit_pinned", bundle: Bundle(for: SharedData.self))
                errorAlertMessage = result
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_edit_pinned", bundle: Bundle(for: SharedData.self))
            errorAlertMessage = error.localizedDescription
        }
    }

    private func deleteAlias(alias: Aliases) async {
        do {
            let result = try await aliasesViewModel.deleteAlias(aliasId: alias.id)
            if result == "204" {
                if selectedAlias?.id == alias.id {
                    selectedAlias = nil
                }
                // Instead of reloading the entire list, remove just this alias
                if let index = aliasesViewModel.aliasList?.data.firstIndex(where: { $0.id == alias.id }) {
                    aliasesViewModel.aliasList?.data.remove(at: index)
                }
            } else {
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_deleting_alias")
                errorAlertMessage = result
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_deleting_alias")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func forgetAlias(alias: Aliases) async {
        do {
            let result = try await aliasesViewModel.forgetAlias(aliasId: alias.id)
            if result == "204" {
                if selectedAlias?.id == alias.id {
                    selectedAlias = nil
                }
                // Instead of reloading the entire list, remove just this alias
                if let aliasList = aliasesViewModel.aliasList,
                   let index = aliasList.data.firstIndex(where: { $0.id == alias.id })
                {
                    aliasesViewModel.aliasList?.data.remove(at: index)
                }
            } else {
                activeAlert = .error
                showAlert = true
                errorAlertTitle = String(localized: "error_forgetting_alias")
                errorAlertMessage = result
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_forgetting_alias")
            errorAlertMessage = error.localizedDescription
        }
    }

    private func deleteAlias(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            if let aliases = aliasesViewModel.aliasList?.data {
                let item = aliases[index]
                if selectedAlias?.id == item.id {
                    selectedAlias = nil
                }
                aliasInContextMenu = item

                activeAlert = .deleteAlias
                showAlert = true

                // Remove from the collection for the smooth animation
                aliasesViewModel.aliasList?.data.remove(atOffsets: offsets)
            }
        }
    }

    private func forgetAlias(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            if let aliases = aliasesViewModel.aliasList?.data {
                let item = aliases[index]
                if selectedAlias?.id == item.id {
                    selectedAlias = nil
                }
                aliasInContextMenu = item

                activeAlert = .forgetAlias
                showAlert = true

                // Remove from the collection for the smooth animation
                aliasesViewModel.aliasList?.data.remove(atOffsets: offsets)
            }
        }
    }

    private func restoreAlias(alias: Aliases) async {
        do {
            _ = try await aliasesViewModel.restoreAlias(aliasId: alias.id)
            // Instead of reloading the entire list, mark this alias as restored
            if let index = aliasesViewModel.aliasList?.data.firstIndex(where: { $0.id == alias.id }) {
                // If we were only showing deleted aliases, remove it from the list
                if aliasesViewModel.aliasSortFilterRequest.onlyDeletedAliases {
                    aliasesViewModel.aliasList?.data.remove(at: index)
                } else {
                    aliasesViewModel.aliasList?.data[index].deleted_at = nil
                }
            }
        } catch {
            activeAlert = .error
            showAlert = true
            errorAlertTitle = String(localized: "error_restoring_alias")
            errorAlertMessage = error.localizedDescription
        }
    }

    func getFilterChips() -> [AddyChipModel] {
        return [
            AddyChipModel(chipId: "filter_all_aliases", label: String(localized: "filter_all_aliases")),
            AddyChipModel(chipId: "filter_pinned_aliases", label: String(localized: "filter_pinned_aliases")),
            AddyChipModel(chipId: "filter_active_aliases", label: String(localized: "filter_active_aliases")),
            AddyChipModel(chipId: "filter_inactive_aliases", label: String(localized: "filter_inactive_aliases")),
            AddyChipModel(chipId: "filter_deleted_aliases", label: String(localized: "filter_deleted_aliases")),
            AddyChipModel(chipId: "filter_watched_only", label: String(localized: "filter_watched_only")),
            AddyChipModel(chipId: "filter_custom", label: String(localized: "filter_custom")),
        ]
    }
}

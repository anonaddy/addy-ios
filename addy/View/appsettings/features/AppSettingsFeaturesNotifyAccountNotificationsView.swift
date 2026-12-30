//
//  AppSettingsFeaturesNotifyAccountNotificationsView 2.swift
//  addy
//
//  Created by Stijn van de Water on 23/08/2024.
//

import addy_shared
import SwiftUI

struct AppSettingsFeaturesNotifyAccountNotificationsView: View {
    @State var isShowingAccountNotificationsView: Bool = false
    @State var notifyAccountNotifications: Bool = false
    @State var notifyAccountNotificationsOffers: Bool = false

    var body: some View {
        #if DEBUG
            let _ = Self._printChanges()
        #endif
        List {
            Image("feature_account_notifications").resizable().scaledToFit().frame(maxWidth: .infinity, alignment: .center).listRowInsets(EdgeInsets())

            Section {
                AddyToggle(isOn: $notifyAccountNotifications, title: String(localized: "enable_feature"), description: String(localized: "notify_account_notifications_feature_section_desc"))
                    .onAppear {
                        self.notifyAccountNotifications = MainViewState.shared.settingsManager.getSettingsBool(key: .notifyAccountNotifications)
                    }
                    .onChange(of: notifyAccountNotifications) {
                        // Only fire when the value is NOT the same as the value already in the model
                        if notifyAccountNotifications != MainViewState.shared.settingsManager.getSettingsBool(key: .notifyAccountNotifications) {
                            MainViewState.shared.settingsManager.putSettingsBool(key: .notifyAccountNotifications, boolean: notifyAccountNotifications)
                            BackgroundWorkerHelper.shared.scheduleAppRefresh()
                        }
                    }

                AddyToggle(isOn: $notifyAccountNotificationsOffers, title: String(localized: "notify_account_notifications_offers_title"), description: String(localized: "notify_account_notifications_offers_desc"))
                    .onAppear {
                        self.notifyAccountNotificationsOffers = MainViewState.shared.settingsManager.getSettingsBool(key: .notifyAccountNotificationsOffers)
                    }
                    .onChange(of: notifyAccountNotificationsOffers) {
                        if notifyAccountNotificationsOffers != MainViewState.shared.settingsManager.getSettingsBool(key: .notifyAccountNotificationsOffers) {
                            MainViewState.shared.settingsManager.putSettingsBool(key: .notifyAccountNotificationsOffers, boolean: notifyAccountNotificationsOffers)
                        }
                    }

                if AddyIo.isUsingHostedInstance() {
                    AddySection(title: String(localized: "view_account_notifications"), description: String(localized: "view_account_notifications_desc")) {
                        isShowingAccountNotificationsView = true
                    }
                }
            } footer: {
                Text(String(localized: "notify_account_notifications_feature_section_desc")).padding(.top)
            }
        }.sheet(isPresented: $isShowingAccountNotificationsView) {
            // AccountNotificationsView has its own navigationStack, always go compact to make the dismiss button appear in the underlying sheet
            AccountNotificationsView(horizontalSize: UserInterfaceSizeClass.compact)
                .presentationDetents([.large])
        }
        .navigationTitle(String(localized: "feature_notify_account_notifications"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    AppSettingsFeaturesNotifyAccountNotificationsView()
}

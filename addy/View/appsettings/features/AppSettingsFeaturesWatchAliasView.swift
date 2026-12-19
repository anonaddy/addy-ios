//
//  AppSettingsFeaturesWatchAliasView.swift
//  addy
//
//  Created by Stijn van de Water on 12/06/2024.
//

import addy_shared
import SwiftUI

struct AppSettingsFeaturesWatchAliasView: View {
    @State var watchAlias = true
    @State var showDescription = false

    var body: some View {
        #if DEBUG
            let _ = Self._printChanges()
        #endif
        List {
            Image("feature_watch_alias").resizable().scaledToFit().frame(maxWidth: .infinity, alignment: .center).listRowInsets(EdgeInsets())

            Section {
                AddyToggle(isOn: $watchAlias, title: String(localized: "enable_feature"), description: String(localized: "enable_feature_always")).disabled(true)

                AddyToggle(isOn: $showDescription, title: String(localized: "watch_alias_show_description_title"), description: String(localized: "watch_alias_show_description_desc"))
                    .onAppear {
                        self.showDescription = MainViewState.shared.settingsManager.getSettingsBool(key: .watchAliasShowDescription)
                    }
                    .onChange(of: showDescription) {
                        if showDescription != MainViewState.shared.settingsManager.getSettingsBool(key: .watchAliasShowDescription) {
                            MainViewState.shared.settingsManager.putSettingsBool(key: .watchAliasShowDescription, boolean: showDescription)
                        }
                    }
            } footer: {
                Text(String(localized: "watch_alias_feature_desc")).padding(.top)
            }
        }
        .navigationTitle(String(localized: "watch_alias"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    AppSettingsFeaturesWatchAliasView()
}

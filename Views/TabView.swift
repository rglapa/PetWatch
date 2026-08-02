//
//  TabView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/9/26.
//

import SwiftUI

enum AppTab {
    case home, pets, map, settings
}

struct MainTabView: View {
    @State private var selection: AppTab = .home
    
    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: .home) {
                HomeView()
                    .environment(\.activeTab, $selection)
            }
            
            Tab("Pets", systemImage: "pawprint.fill", value: .pets) {
                PetListView()
            }
            
            Tab("Map", systemImage: "map", value: .map) {
                MapView()
            }
            
            Tab("Settings", systemImage: "gear", value: .settings) {
                SettingsView()
            }
        }
    }
}

private struct ActiveTabKey: EnvironmentKey {
    static let defaultValue: Binding<AppTab> = .constant(.home)
}

extension EnvironmentValues {
    var activeTab: Binding<AppTab> {
        get { self[ActiveTabKey.self] }
        set { self[ActiveTabKey.self] = newValue }
    }
}

#Preview {
    MainTabView()
}

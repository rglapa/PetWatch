//
//  TabView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/9/26.
//

import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                Text("Home")
            }
            
            Tab("Pets", systemImage: "pawprint.fill") {
                PetListView()
            }
            
            Tab("Map", systemImage: "map") {
                MapView()
            }
            
            Tab("Settings", systemImage: "gear") {
                Text("Settings")
            }
        }
    }
}

#Preview {
    MainTabView()
}

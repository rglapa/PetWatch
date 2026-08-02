//
//  PetWristApp.swift
//  PetWrist Watch App
//

import SwiftUI
import SwiftData

#if os(watchOS)
@main
struct PetWristApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Pet.self,
            PetPicture.self,
            BluetoothTagModel.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            let fallbackConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [fallbackConfig])
        }
    }()

    var body: some Scene {
        WindowGroup {
            PetWristListView()
        }
        .modelContainer(sharedModelContainer)
    }
}
#endif

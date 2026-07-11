import SwiftUI
import SwiftData
import Playgrounds

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Pet.self)
    }
}

struct ContentView: View {
    var body: some View {
        MainTabView()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Pet.self, configurations: config)
    
    for pet in Pet.samples {
        container.mainContext.insert(pet)
    }
    
    return ContentView()
        .modelContainer(container)
}

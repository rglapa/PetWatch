import SwiftUI
import SwiftData
import Playgrounds

#if os(iOS)
@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Pet.self)
    }
}
#endif

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        MainTabView()
            .environment(LocationManager.shared)
            .onAppear {
                // Link the background location manager to our database context
                LocationManager.shared.modelContext = modelContext
            }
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

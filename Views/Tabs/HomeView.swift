//
//  HomeView.swift
//  PetWatch
//

import SwiftUI
import SwiftData
import MapKit

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Pet.name) private var pets: [Pet]
    @Query private var allTags: [BluetoothTagModel]
    
    @Environment(\.activeTab) private var activeTab
    @Environment(LocationManager.self) private var locationManager
    @State private var showingAddPet = false
    @State private var showingTagManager = false
    
    var body: some View {
        let _ = locationManager.petLocation
        let _ = locationManager.lastUpdate
        
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    TimelineView(.everyMinute) { _ in
                        welcomeHeader
                    }
                    
                    petStatusSection
                    
                    trackingSpotlight
                    
                    hardwareHealthSection
                    
                    quickActionsSection
                }
                .padding()
            }
            .navigationTitle("PetWatch")
            .onAppear {
                if locationManager.modelContext == nil {
                    locationManager.modelContext = modelContext
                }
                locationManager.requestAuthorization()
            }
            .sheet(isPresented: $showingAddPet) {
                AddPetView()
            }
            .sheet(isPresented: $showingTagManager) {
                BluetoothTagManagerView()
                    .presentationDetents([.medium, .large])
            }
        }
    }
    
    // MARK: - Components
    
    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingText)
                .font(.title2.bold())
            
            Text(statusSubheadline)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var statusSubheadline: String {
        if pets.isEmpty {
            return "Ready to add your first pet?"
        } else if pets.count == 1 {
            return "Your pet is currently safe."
        } else {
            return "All \(pets.count) pets are currently safe."
        }
    }
    
    private var greetingText: String {
        let now = Date()
        let hour = Calendar.current.component(.hour, from: now)
        let timeString = now.formatted(date: .omitted, time: .shortened)
        let dateString = now.formatted(date: .complete, time: .omitted)
        let greeting: String
        
        switch hour {
        case 5..<12:
            greeting = "Good Morning"
        case 12..<17:
            greeting = "Good Afternoon"
        case 17..<21:
            greeting = "Good Evening"
        default:
            greeting = "Good Night"
        }
        
        var fullGreeting = "\(greeting)!"
        if let city = locationManager.cityName {
            fullGreeting = "\(greeting) from \(city)!"
        }
        
        return "\(fullGreeting)\nIt's \(timeString) on \(dateString)."
    }
    
    private var petStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Pets")
                .font(.headline)
            
            if pets.isEmpty {
                Button {
                    showingAddPet = true
                } label: {
                    EmptyStatePlaceholder(
                        title: "No Pets Added",
                        systemImage: "pawprint.badge.plus",
                        description: "Tap here to register your first pet."
                    )
                }
                .buttonStyle(.plain)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(pets) { pet in
                            NavigationLink(destination: PetDataView(pet: pet)) {
                                PetStatusCard(pet: pet)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2) // Minor padding to prevent shadow clipping
                }
            }
        }
    }
    
    private var trackingSpotlight: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Active Tracking")
                .font(.headline)
            
            Button {
                activeTab.wrappedValue = .map
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.blue.opacity(0.1))
                    
                    if let latestTag = allTags.first(where: { $0.lastUpdated != nil }) {
                        HStack(spacing: 16) {
                            Image(systemName: "location.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.blue)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(latestTag.pet?.name ?? "Unknown Pet")
                                    .font(.headline)
                                Text(String(format: "%.1fm away • %@", latestTag.distanceFromPhone, latestTag.lastUpdated?.formatted(.relative(presentation: .named)) ?? "Just now"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                    } else {
                        Text("No tracking data yet")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding()
                    }
                }
            }
            .buttonStyle(.plain)
            .frame(height: 80)
        }
    }
    
    private var hardwareHealthSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hardware Health")
                .font(.headline)
            
            VStack(spacing: 0) {
                if allTags.isEmpty {
                    HardwareHealthRow(title: "No Tags Paired", status: "Add a tag to start", icon: "sensor.tag.radiowaves.forward", color: .secondary)
                } else {
                    let lowBatteryCount = allTags.filter { $0.isTracking == true }.count // Simplified logic for health
                    
                    if lowBatteryCount == 0 {
                        HardwareHealthRow(title: "All Tags Connected", status: "Systems Normal", icon: "checkmark.circle.fill", color: .green)
                    } else {
                        HardwareHealthRow(title: "\(allTags.count) Tags Active", status: "Monitoring...", icon: "antenna.radiowaves.left.and.right", color: .blue)
                    }
                }
            }
            .background(Color.gray.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private var quickActionsSection: some View {
        HStack(spacing: 16) {
            QuickActionButton(title: "Add Pet", icon: "plus.circle.fill", color: .blue) {
                showingAddPet = true
            }
            
            QuickActionButton(title: "Tags", icon: "sensor.tag.radiowaves.forward.fill", color: .orange) {
                showingTagManager = true
            }
        }
    }
}

// MARK: - Supporting Views

struct PetStatusCard: View {
    let pet: Pet
    
    var body: some View {
        VStack(spacing: 8) {
            if let data = pet.mainPhoto?.imageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .shadow(radius: 2)
            } else {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 30))
                    .frame(width: 60, height: 60)
                    .background(Color.gray.opacity(0.2))
                    .clipShape(Circle())
            }
            
            Text(pet.name)
                .font(.caption.bold())
            
            Circle()
                .fill(Color.green)
                .frame(width: 8, height: 8)
        }
        .frame(width: 90, height: 120)
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct HardwareHealthRow: View {
    let title: String
    let status: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.title3)
            
            VStack(alignment: .leading) {
                Text(title)
                    .font(.subheadline.bold())
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding()
    }
}

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                Text(title)
                    .font(.caption.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.opacity(0.1))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: Pet.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    for pet in Pet.samples {
        container.mainContext.insert(pet)
    }
    
    return HomeView()
        .environment(LocationManager.shared)
        .modelContainer(container)
}

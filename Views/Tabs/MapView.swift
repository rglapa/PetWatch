//
//  MapView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/10/26.
//

import SwiftUI
import MapKit
import SwiftData

struct MapView: View {
    @Environment(\.modelContext) private var modelContext
    // Query all tags from the database to show them on the map
    @Query private var allTags: [BluetoothTagModel]
    
    let sanFrancisco = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
    
    // Use the centralized LocationManager from PetMonitor.swift
    @Environment(LocationManager.self) private var locationManager
    @State private var showingBackgroundSettings = false
    @State private var showingTagManager = false
    
    // Camera Position wrapper
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var selectedTagID: PersistentIdentifier?
    @State private var showingPetDetailSheet = false
    @State private var sheetDetent: PresentationDetent = .medium
    
    var body: some View {
        NavigationStack {
            let _ = locationManager.petLocation
            let _ = locationManager.lastUpdate
            
            ZStack(alignment: .bottom) {
                Map(position: $cameraPosition, selection: $selectedTagID) {
                    // Shows the blue dot for user location
                    UserAnnotation()
                    
                    // Simulated User and Pet for testing (guaranteed visibility)
                    if locationManager.isSimulating, let loc = locationManager.petLocation {
                        Annotation("You (Simulating)", coordinate: loc.coordinate) {
                            ZStack {
                                Circle()
                                    .fill(.white)
                                    .frame(width: 26, height: 26)
                                Circle()
                                    .fill(.blue)
                                    .frame(width: 20, height: 20)
                            }
                        }
                        
                        // Guaranteed Simulated Pet Marker (bypasses database lag for 30FPS)
                        let simulatedCoord: CLLocationCoordinate2D = {
                            let dist = locationManager.simulatedPetDistance
                            let earthRadius = 6371000.0
                            let lat = loc.coordinate.latitude * .pi / 180.0
                            let latOffset = (dist / earthRadius) * cos(.pi / 4) // Stable 45 degree bearing
                            let lonOffset = (dist / (earthRadius * cos(lat))) * sin(.pi / 4)
                            return CLLocationCoordinate2D(
                                latitude: loc.coordinate.latitude + (latOffset * 180.0 / .pi),
                                longitude: loc.coordinate.longitude + (lonOffset * 180.0 / .pi)
                            )
                        }()
                        
                        Annotation("Simulated Pet", coordinate: simulatedCoord) {
                            Image(systemName: "pawprint.circle.fill")
                                .resizable()
                                .frame(width: 30, height: 30)
                                .foregroundStyle(.white)
                                .background(.orange)
                                .clipShape(Circle())
                                .shadow(radius: 2)
                        }
                    }
                    
                    // Standard system balloon marker
                    Marker("SF City Hall", coordinate: sanFrancisco)
                    
                    // Show every tag from the database
                    ForEach(allTags) { tag in
                        // Only show DB markers if we aren't simulating (to avoid duplicates)
                        if !locationManager.isSimulating {
                            tagMarker(for: tag)
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }
                .safeAreaInset(edge: .top) {
                    HStack(spacing: 12) {
                        Button {
                            showingTagManager = true
                        } label: {
                            Label("Bluetooth Tags", systemImage: "sensor.tag.radiowaves.forward")
                                .font(.subheadline.bold())
                                .padding(8)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                        }
                        
                        Button {
                            // Smoothly pan to SF once at the start of the trip
                            withAnimation(.easeInOut(duration: 2.0)) {
                                cameraPosition = .camera(MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194), distance: 2000))
                            }
                            // Start simulation after the pan animation finishes
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                locationManager.simulateTrip()
                            }
                        } label: {
                            Label("Test Trip", systemImage: "figure.walk")
                                .font(.subheadline.bold())
                                .padding(8)
                                .background(.blue.opacity(0.8))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }
                .onChange(of: selectedTagID) { oldValue, newValue in
                    if let newValue {
                        if let tag = allTags.first(where: { $0.id == newValue }), 
                           let lat = tag.latitude, 
                           let lon = tag.longitude {
                            withAnimation {
                                cameraPosition = .camera(MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon), distance: 1000))
                            }
                        }
                        // Show the sheet when a tag is selected
                        showingPetDetailSheet = true
                    }
                }
                
                // Overlay for background tracking status
                VStack {
                    Spacer()
                    if locationManager.authorizationStatus != .authorizedAlways && selectedTagID == nil {
                        VStack(spacing: 12) {
                            Text("Background Tracking Disabled")
                                .font(.headline)
                            Text("To track your pet in the background, set location permission to 'Always'.")
                                .font(.caption)
                                .multilineTextAlignment(.center)
                            
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .padding()
                    }
                }
            }
            .navigationTitle("Pet Map")
            .sheet(isPresented: $showingTagManager) {
                BluetoothTagManagerView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showingPetDetailSheet, onDismiss: {
                selectedTagID = nil
                sheetDetent = .medium // Reset for next time
            }) {
                if let selectedTagID, 
                   let selectedTag = allTags.first(where: { $0.id == selectedTagID }), 
                   let pet = selectedTag.pet {
                    PetIconView(pet: pet, currentDetent: $sheetDetent)
                        .presentationDetents([.medium, .large], selection: $sheetDetent)
                        .presentationDragIndicator(.visible)
                }
            }
            .onAppear {
                // Ensure the context is linked (extra safety)
                if locationManager.modelContext == nil {
                    locationManager.modelContext = modelContext
                }
                locationManager.requestAuthorization()
                locationManager.startTracking()
            }
            .onDisappear {
                locationManager.stopTracking()
            }
        }
    }
    @MapContentBuilder
    private func tagMarker(for tag: BluetoothTagModel) -> some MapContent {
        if let lat = tag.latitude, let lon = tag.longitude {
            Annotation(tag.name, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon)) {
                Image(systemName: "pawprint.circle.fill")
                    .resizable()
                    .frame(width: 30, height: 30)
                    .foregroundStyle(.white)
                    .background(.orange)
                    .clipShape(Circle())
                    .shadow(radius: 2)
            }
            .tag(tag.id)
        }
    }
}

#Preview {
    MapView()
        .environment(LocationManager.shared)
        .modelContainer(for: Pet.self, inMemory: true)
}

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
    // Query all tags from the database to show them on the map
    @Query private var allTags: [BluetoothTagModel]
    
    let sanFrancisco = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
    
    // Use the centralized LocationManager from PetMonitor.swift
    @State private var locationManager = LocationManager.shared
    @State private var showingBackgroundSettings = false
    @State private var showingTagManager = false
    @State private var showingAddTag = false
    
    // Camera Position wrapper
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var selectedTagID: PersistentIdentifier?
    @State private var showingPetDetailSheet = false
    @State private var sheetDetent: PresentationDetent = .medium
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $cameraPosition, selection: $selectedTagID) {
                    // Shows the blue dot for user location
                    UserAnnotation()
                    
                    // Standard system balloon marker
                    Marker("SF City Hall", coordinate: sanFrancisco)
                    
                    // Show every tag from the database as a "dot" (Marker)
                    ForEach(allTags) { tag in
                        if let lat = tag.latitude, let lon = tag.longitude {
                            Marker(tag.name, systemImage: "pawprint.fill", coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))
                                .tint(.orange)
                                .tag(tag.id) // Explicitly tag each marker with the model's stable ID
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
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
                
                // Add Tag Floating Button
                VStack {
                    HStack {
                        Spacer()
                        Button {
                            showingAddTag = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .resizable()
                                .frame(width: 50, height: 50)
                                .foregroundStyle(.blue)
                                .background(.white)
                                .clipShape(Circle())
                                .shadow(radius: 4)
                        }
                        .padding(.trailing, 20)
                        .padding(.top, 10)
                    }
                    Spacer()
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
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingTagManager = true
                    } label: {
                        Image(systemName: "sensor.tag.radiowaves.forward")
                    }
                }
                
//                ToolbarItem(placement: .topBarTrailing) {
//                    Button {
//                        locationManager.startTracking()
//                    } label: {
//                        Label("Start Tracking", systemImage: "play.fill")
//                    }
//                }
            }
            .sheet(isPresented: $showingTagManager) {
                BluetoothTagManagerView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showingAddTag) {
                AddTagView()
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
                locationManager.requestAuthorization()
                locationManager.startTracking()
            }
            .onDisappear {
                locationManager.stopTracking()
            }
        }
    }
}

#Preview {
    MapView()
        .modelContainer(for: Pet.self, inMemory: true)
}

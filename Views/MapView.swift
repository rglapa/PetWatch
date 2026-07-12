//
//  MapView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/10/26.
//

import SwiftUI
import MapKit

struct MapView: View {
    let sanFrancisco = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
    
    // Use the centralized LocationManager from PetMonitor.swift
    @State private var locationManager = LocationManager()
    @State private var showingBackgroundSettings = false
    @State private var showingTagManager = false
    @State private var showingAddTag = false
    
    // Camera Position wrapper
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    
    var body: some View {
        NavigationStack {
            ZStack {
                Map(position: $cameraPosition) {
                    // Shows the blue dot for user location
                    UserAnnotation()
                    
                    // Standard system balloon marker
                    Marker("SF City Hall", coordinate: sanFrancisco)
                    
                    // If we have a tracked pet location, show it
                    if let location = locationManager.petLocation {
                        Annotation("Pet", coordinate: location.coordinate) {
                            Image(systemName: "pawprint.circle.fill")
                                .resizable()
                                .frame(width: 30, height: 30)
                                .foregroundStyle(.orange)
                                .background(.white)
                                .clipShape(Circle())
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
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
                    if locationManager.authorizationStatus != .authorizedAlways {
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
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        locationManager.startTracking()
                    } label: {
                        Label("Start Tracking", systemImage: "play.fill")
                    }
                }
            }
            .sheet(isPresented: $showingTagManager) {
                BluetoothTagManagerView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showingAddTag) {
                AddTagView()
            }
            .onAppear {
                locationManager.requestAuthorization()
            }
        }
    }
}

#Preview {
    MapView()
}

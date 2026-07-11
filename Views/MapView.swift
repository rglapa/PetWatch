//
//  MapView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/10/26.
//

import SwiftUI
import MapKit
import CoreLocation

// A simple manager to handle location permissions explicitly
@Observable
class LocationManager {
    private let manager = CLLocationManager()
    
    init() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }
}

struct MapView: View {
    let sanFrancisco = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
    
    // Explicitly track the location manager to handle permissions
    @State private var locationManager = LocationManager()
    
    // Camera Position wrapper - starts by showing user location
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    
    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition) {
                // Shows the blue dot for user location
                UserAnnotation()
                
                // Standard system balloon marker
                Marker("SF City Hall", coordinate: sanFrancisco)
                
                // Custom SwiftUI view as an annotation
                Annotation("Custom View", coordinate: CLLocationCoordinate2D(latitude: 37.7949, longitude: -122.4194)) {
                    VStack {
                        Image(systemName: "star.circle.fill")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .foregroundStyle(.purple)
                        Text("Favorites")
                            .font(.caption)
                            .background(.white.opacity(0.8))
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .mapControls {
                MapUserLocationButton() // Button to snap back to user location
                MapCompass()
                MapScaleView()
            }
            .navigationTitle("Map")
            .onAppear {
                // Request permission when the map appears
                locationManager.requestAuthorization()
            }
        }
    }
}

#Preview {
    MapView()
}

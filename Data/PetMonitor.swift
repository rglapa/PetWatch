//
//  PetMonitor.swift
//  PetWatch
//

import Foundation
import CoreLocation
import SwiftData
import MapKit

@Observable
class LocationManager: NSObject, CLLocationManagerDelegate {
    static let shared = LocationManager()
    
    private let manager = CLLocationManager()
    var petLocation: CLLocation?
    var cityName: String?
    var lastUpdate: Date = .now
    
    // Efficiency: Track the last time we performed a permanent save
    private var lastSaveTime: Date = .distantPast
    private let minimumSaveInterval: TimeInterval = 1.0 // Save more frequently for better map persistence
    
    // The context used to update pet tag locations in the background
    var modelContext: ModelContext?
    
    // Authorization status tracking
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    // Simulation state
    var isSimulating: Bool = false
    var simulatedPetDistance: Double = 5.0
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        
        // Live updates: Get updates as often as possible for smooth map tracking
        manager.distanceFilter = kCLDistanceFilterNone
        
        // On-Demand: We only want updates when the user is looking at the map
        manager.allowsBackgroundLocationUpdates = false
        #if !os(watchOS)
        manager.showsBackgroundLocationIndicator = false
        manager.pausesLocationUpdatesAutomatically = false
        #endif
        
        self.authorizationStatus = manager.authorizationStatus
    }
    
    func requestAuthorization() {
        manager.requestAlwaysAuthorization()
    }
    
    func startTracking() {
        manager.startUpdatingLocation()
    }
    
    // Explicitly refresh all tag positions based on their current distance and the last known phone location
    @MainActor
    func refreshAllTagPositions() {
        guard let currentLocation = petLocation else { return }
        updateConnectedTags(with: currentLocation, performSave: true)
        lastUpdate = .now
    }
    
    func stopTracking() {
        manager.stopUpdatingLocation()
    }
    
    // MARK: - Logic to enable/disable real-time tracking for a tag
    
    func setTracking(_ isTracking: Bool, for identifier: UUID) {
        guard let context = modelContext else { return }
        
        let descriptor = FetchDescriptor<BluetoothTagModel>(
            predicate: #Predicate { $0.identifier == identifier }
        )
        
        if let tags = try? context.fetch(descriptor), let tag = tags.first {
            tag.isTracking = isTracking
            try? context.save()
        }
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        print("📍 GPS Update: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        
        Task { @MainActor in
            // Always update the UI-facing property for smoothness
            self.petLocation = location
            self.lastUpdate = .now
            
            // Update city name if it's been a while or we don't have one
            if self.cityName == nil {
                if let request = MKReverseGeocodingRequest(location: location) {
                    do {
                        let mapItems = try await request.mapItems
                        self.cityName = mapItems.first?.addressRepresentations?.cityName
                    } catch {
                        print("Reverse geocoding failed: \(error)")
                    }
                }
            }
            
            // Update all Bluetooth tags that are currently marked as "tracking"
            let now = Date.now
            let shouldSave = now.timeIntervalSince(lastSaveTime) >= minimumSaveInterval
            
            if shouldSave {
                lastSaveTime = now
                UserDefaults.standard.set(location.coordinate.latitude, forKey: "savedLatitude")
                UserDefaults.standard.set(location.coordinate.longitude, forKey: "savedLongitude")
                print("💾 Saved location to UserDefaults")
            }
            
            // Perform the tag update (and save if it's time or if we are simulating)
            updateConnectedTags(with: location, performSave: shouldSave || self.isSimulating)
        }
    }
    
    private func updateConnectedTags(with location: CLLocation, performSave: Bool) {
        guard let context = modelContext else { 
            print("⚠️ Cannot update tags: ModelContext is nil")
            return 
        }
        
        // Fetch all tags - we treat all paired tags as "active" for this live demo
        let descriptor = FetchDescriptor<BluetoothTagModel>()
        
        if let trackingTags = try? context.fetch(descriptor) {
            for tag in trackingTags {
                // Process "Time of Flight" distance (simulated or real)
                // We use a combination of stable hash and current time for the bearing
                // so the pet "wanders" slowly around the user.
                let hash = abs(tag.identifier.uuidString.hashValue)
                let timeRotation = Date.now.timeIntervalSince1970.truncatingRemainder(dividingBy: 360) * (.pi / 180.0)
                let bearing = (Double(hash % 360) * .pi / 180.0) + (timeRotation * 0.1) // 10% rotation speed
                
                // Earth's radius in meters
                let earthRadius = 6371000.0
                let lat = location.coordinate.latitude * .pi / 180.0
                
                // Convert distance and bearing to coordinate offsets
                let latOffset = (tag.distanceFromPhone / earthRadius) * cos(bearing)
                let lonOffset = (tag.distanceFromPhone / (earthRadius * cos(lat))) * sin(bearing)
                
                tag.latitude = location.coordinate.latitude + (latOffset * 180.0 / .pi)
                tag.longitude = location.coordinate.longitude + (lonOffset * 180.0 / .pi)
                tag.bearingAzimuth = bearing
                tag.lastUpdated = .now
                tag.isTracking = true
                
                let time = Date.now.formatted(date: .omitted, time: .standard)
                print("🐾 [\(time)] TRACKING: \(tag.name) | Distance: \(String(format: "%.2f", tag.distanceFromPhone))m | Lat: \(tag.latitude!) | Lon: \(tag.longitude!)")
            }
            
            if performSave {
                do {
                    try context.save()
                    print("✅ Database Saved")
                } catch {
                    print("❌ Database Save Failed: \(error)")
                }
            }
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        self.authorizationStatus = manager.authorizationStatus
        
        // Auto-start tracking if authorized
        if manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse {
            manager.startUpdatingLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location manager failed: \(error.localizedDescription)")
    }
    
    // MARK: - Debug Simulation
    
    func simulateTrip() {
        guard let context = modelContext else { return }
        
        let startLat = 37.7749
        let startLon = -122.4194
        
        // Ensure there is at least one tag in the DB for later, 
        // but the simulation will primarily use local state for smoothness
        let descriptor = FetchDescriptor<BluetoothTagModel>()
        if let tags = try? context.fetch(descriptor), tags.isEmpty {
            let demoTag = BluetoothTagModel(identifier: UUID(), name: "Demo Pet Tag")
            demoTag.isTracking = true
            demoTag.latitude = startLat
            demoTag.longitude = startLon
            context.insert(demoTag)
            try? context.save()
        }
        
        // Setup initial state on MainActor
        Task { @MainActor in
            self.isSimulating = true
            self.petLocation = CLLocation(latitude: startLat, longitude: startLon)
        }
        
        // 30 FPS Simulation (Very Smooth)
        let duration: TimeInterval = 10.0
        let fps: Double = 30.0
        let totalSteps = Int(duration * fps)
        
        for i in 1...totalSteps {
            let delay = Double(i) / fps
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                let progress = Double(i) / Double(totalSteps)
                
                // Calculate new position
                let newLat = startLat + (progress * 0.005) // Move ~500m
                let newLon = startLon + (progress * 0.005)
                let mockLocation = CLLocation(latitude: newLat, longitude: newLon)
                
                // Simulate "Time of Flight" distance changing (oscillating between 2m and 25m)
                let simulatedDistance = 13.5 + (sin(progress * .pi * 4) * 11.5)
                
                Task { @MainActor in
                    self.petLocation = mockLocation
                    self.simulatedPetDistance = simulatedDistance
                    
                    // Update all tags in simulation with the new distance
                    if let tags = try? context.fetch(FetchDescriptor<BluetoothTagModel>()) {
                        for tag in tags {
                            tag.distanceFromPhone = simulatedDistance
                        }
                    }
                    
                    // Update database tags less frequently (every 10 frames) to avoid overhead
                    if i % 10 == 0 || i == totalSteps {
                        self.updateConnectedTags(with: mockLocation, performSave: true)
                    }
                    
                    if i == totalSteps {
                        self.isSimulating = false
                    }
                }
            }
        }
    }
}

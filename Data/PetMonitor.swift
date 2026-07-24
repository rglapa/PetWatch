//
//  PetMonitor.swift
//  PetWatch
//

import Foundation
import CoreLocation
import SwiftData

@Observable
class LocationManager: NSObject, CLLocationManagerDelegate {
    static let shared = LocationManager()
    
    private let manager = CLLocationManager()
    var petLocation: CLLocation?
    
    // Efficiency: Track the last time we performed a permanent save
    private var lastSaveTime: Date = .distantPast
    private let minimumSaveInterval: TimeInterval = 5.0 // Save at most every 5 seconds
    
    // The context used to update pet tag locations in the background
    var modelContext: ModelContext?
    
    // Authorization status tracking
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        
        // Efficiency: Don't wake up the app unless we move at least 5 meters
        manager.distanceFilter = 5.0
        
        // On-Demand: We only want updates when the user is looking at the map
        manager.allowsBackgroundLocationUpdates = false
        manager.showsBackgroundLocationIndicator = false
        manager.pausesLocationUpdatesAutomatically = true
        
        self.authorizationStatus = manager.authorizationStatus
    }
    
    func requestAuthorization() {
        manager.requestAlwaysAuthorization()
    }
    
    func startTracking() {
        manager.startUpdatingLocation()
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
        
        // Always update the UI-facing property for smoothness
        self.petLocation = location
        
        // Update all Bluetooth tags that are currently marked as "tracking"
        // We do this EVERY time for a "Live" feel on the map
        let now = Date.now
        let shouldSave = now.timeIntervalSince(lastSaveTime) >= minimumSaveInterval
        
        if shouldSave {
            lastSaveTime = now
            
            // Update physical storage periodically
            UserDefaults.standard.set(location.coordinate.latitude, forKey: "savedLatitude")
            UserDefaults.standard.set(location.coordinate.longitude, forKey: "savedLongitude")
        }
        
        // Perform the tag update (and save if it's time)
        updateConnectedTags(with: location, performSave: shouldSave)
    }
    
    private func updateConnectedTags(with location: CLLocation, performSave: Bool) {
        guard let context = modelContext else { return }
        
        // Fetch all tags that are currently connected/tracking
        let descriptor = FetchDescriptor<BluetoothTagModel>(
            predicate: #Predicate { $0.isTracking == true }
        )
        
        if let trackingTags = try? context.fetch(descriptor) {
            for tag in trackingTags {
                tag.latitude = location.coordinate.latitude
                tag.longitude = location.coordinate.longitude
                tag.lastUpdated = .now
            }
            
            if performSave {
                try? context.save()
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
}

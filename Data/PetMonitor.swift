//
//  PetMonitor.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/11/26.
//

import CoreLocation

@Observable
class LocationManager {
    private let manager = CLLocationManager()
    var petLocation: CLLocation?
    
    init() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestAuthorization() {
        manager.requestAlwaysAuthorization()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        self.petLocation = location
        
        UserDefaults.standard.set(location.coordinate.latitude, forKey: "savedLatitude")
        UserDefaults.standard.set(location.coordinate.longitude, forKey: "savedLongitude")
    }
}

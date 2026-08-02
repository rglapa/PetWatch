//
//  PetWristDataManager.swift
//  PetWrist Watch App
//

import Foundation
import Observation
import CoreLocation
import SwiftData

@Observable
final class PetWristDataManager {
    static let shared = PetWristDataManager()
    
    var isPingingTag = false
    var pingMessage: String?
    
    private init() {}
    
    func pingTag(_ tag: BluetoothTagModel) {
        isPingingTag = true
        pingMessage = "Pinging \(tag.name)..."
        
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            self.isPingingTag = false
            self.pingMessage = "Sound played on \(tag.name)"
            
            try? await Task.sleep(for: .seconds(2))
            self.pingMessage = nil
        }
    }
    
    func primaryTag(for pet: Pet) -> BluetoothTagModel? {
        pet.bluetoothTags.first
    }
    
    func formattedDistance(for pet: Pet) -> String {
        guard let tag = primaryTag(for: pet) else { return "No Tag" }
        return String(format: "%.1fm away", tag.distanceFromPhone)
    }
    
    func statusColor(for pet: Pet) -> String {
        guard let tag = primaryTag(for: pet) else { return "gray" }
        return tag.distanceFromPhone < 3.0 ? "green" : "blue"
    }
}

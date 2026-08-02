//
//  UnifiedRangingManager.swift
//  PetWatch
//

import Foundation
import Observation
import CoreBluetooth
import SwiftData
#if canImport(NearbyInteraction)
import NearbyInteraction
#endif

// MARK: - Ranging Technology Enum

enum RangingTechnology: String, Codable, CaseIterable, Identifiable {
    case bleRSSI = "BLE RSSI"
    case uwb = "Ultra-Wideband (UWB)"
    case hybrid = "Hybrid (BLE + UWB)"
    case simulated = "Simulated"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .bleRSSI: return "wave.3.right"
        case .uwb: return "dot.radiowaves.left.and.right"
        case .hybrid: return "bolt.horizontal.circle.fill"
        case .simulated: return "gearshape.2.fill"
        }
    }
    
    var isUWB: Bool {
        self == .uwb || self == .hybrid
    }
    
    var badgeColorName: String {
        switch self {
        case .bleRSSI: return "blue"
        case .uwb: return "purple"
        case .hybrid: return "indigo"
        case .simulated: return "orange"
        }
    }
}

// MARK: - Ranging Update Structure

struct RangingUpdate {
    let tagID: UUID
    let distance: Double
    let technology: RangingTechnology
    let azimuth: Float?
    let elevation: Float?
    let directionVector: (x: Float, y: Float, z: Float)?
    let timestamp: Date
}

// MARK: - Unified Ranging Manager

@Observable
final class UnifiedRangingManager: NSObject {
    static let shared = UnifiedRangingManager()
    
    var activeRangingTechnology: [UUID: RangingTechnology] = [:]
    var latestUpdates: [UUID: RangingUpdate] = [:]
    
    var isUWBHardwareSupported: Bool {
        #if canImport(NearbyInteraction)
        return NISession.deviceCapabilities.supportsPreciseDistanceMeasurement
        #else
        return false
        #endif
    }
    
    #if canImport(NearbyInteraction)
    private var uwbSessions: [UUID: NISession] = [:]
    #endif
    
    private override init() {
        super.init()
    }
    
    // MARK: - Unified Ranging API
    
    func startRanging(for tag: BluetoothTagModel) {
        let tech = tag.rangingTechnology
        activeRangingTechnology[tag.identifier] = tech
        
        switch tech {
        case .uwb, .hybrid:
            if isUWBHardwareSupported {
                startUWBSession(for: tag)
            } else {
                print("⚠️ UWB hardware not supported on this device/environment. Falling back to BLE RSSI ranging for \(tag.name).")
                activeRangingTechnology[tag.identifier] = .bleRSSI
            }
        case .bleRSSI, .simulated:
            // Handled by BluetoothTagViewModel / PetMonitor
            break
        }
    }
    
    func stopRanging(for tag: BluetoothTagModel) {
        #if canImport(NearbyInteraction)
        if let session = uwbSessions[tag.identifier] {
            session.invalidate()
            uwbSessions.removeValue(forKey: tag.identifier)
        }
        #endif
        activeRangingTechnology.removeValue(forKey: tag.identifier)
        latestUpdates.removeValue(forKey: tag.identifier)
    }
    
    // MARK: - Engine Delegation
    
    func processBLERSSIUpdate(for tagID: UUID, distance: Double) {
        // If UWB is active for this tag and supported, give UWB priority over BLE RSSI
        if let tech = activeRangingTechnology[tagID], tech.isUWB, isUWBHardwareSupported {
            return
        }
        
        let update = RangingUpdate(
            tagID: tagID,
            distance: distance,
            technology: .bleRSSI,
            azimuth: nil,
            elevation: nil,
            directionVector: nil,
            timestamp: Date.now
        )
        
        latestUpdates[tagID] = update
    }
    
    // MARK: - UWB NearbyInteraction Logic
    
    private func startUWBSession(for tag: BluetoothTagModel) {
        #if canImport(NearbyInteraction)
        guard isUWBHardwareSupported else { return }
        
        let session = NISession()
        session.delegate = self
        uwbSessions[tag.identifier] = session
        
        print("⚡ UWB NISession initialized for tag \(tag.name)")
        #endif
    }
}

// MARK: - NISessionDelegate

#if canImport(NearbyInteraction)
extension UnifiedRangingManager: NISessionDelegate {
    func session(_ session: NISession, didUpdate nearbyObjects: [NINearbyObject]) {
        for object in nearbyObjects {
            guard let distance = object.distance else { continue }
            
            // Extract direction if available (supported on U1/U2 chip when device is oriented)
            var azimuth: Float? = nil
            var elevation: Float? = nil
            var vector: (x: Float, y: Float, z: Float)? = nil
            
            if let direction = object.direction {
                vector = (direction.x, direction.y, direction.z)
                azimuth = atan2(direction.x, direction.z)
                elevation = asin(direction.y)
            }
            
            // Find tag ID matching this session
            if let (tagID, _) = uwbSessions.first(where: { $0.value === session }) {
                let update = RangingUpdate(
                    tagID: tagID,
                    distance: Double(distance),
                    technology: .uwb,
                    azimuth: azimuth,
                    elevation: elevation,
                    directionVector: vector,
                    timestamp: Date.now
                )
                
                DispatchQueue.main.async {
                    self.latestUpdates[tagID] = update
                    
                    // Update SwiftData model
                    if let context = LocationManager.shared.modelContext {
                        let descriptor = FetchDescriptor<BluetoothTagModel>(
                            predicate: #Predicate { $0.identifier == tagID }
                        )
                        if let tags = try? context.fetch(descriptor), let tag = tags.first {
                            tag.distanceFromPhone = Double(distance)
                            if let azimuth = azimuth {
                                tag.bearingAzimuth = Double(azimuth)
                            }
                            LocationManager.shared.refreshAllTagPositions()
                        }
                    }
                }
            }
        }
    }
    
    func session(_ session: NISession, didRemove nearbyObjects: [NINearbyObject], reason: NINearbyObject.RemovalReason) {
        print("UWB object removed: \(reason)")
    }
    
    func sessionWasSuspended(_ session: NISession) {
        print("UWB Session suspended")
    }
    
    func sessionSuspensionEnded(_ session: NISession) {
        print("UWB Session suspension ended")
    }
    
    func session(_ session: NISession, didInvalidateWith error: Error) {
        print("UWB Session invalidated with error: \(error.localizedDescription)")
    }
}
#endif

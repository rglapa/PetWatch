//
//  BluetoothTag.swift
//  PetWatch
//

import Foundation
import Observation
import CoreBluetooth

// MARK: - Bluetooth Models

struct BluetoothTag: Identifiable, Hashable {
    let id: UUID
    let name: String
    var isConnected: Bool = false
    var batteryLevel: Double = 1.0
    
    // Internal reference to the peripheral for connection logic
    internal var peripheral: CBPeripheral?
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: BluetoothTag, rhs: BluetoothTag) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Bluetooth Logic

@Observable
class BluetoothTagViewModel: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    // Shared instance to avoid multiple CBCentralManagers (fixes XPC errors)
    static let shared = BluetoothTagViewModel()
    
    var tags: [BluetoothTag] = []
    var isScanning = false
    var bluetoothState: CBManagerState = .unknown
    
    private var centralManager: CBCentralManager!
    private var discoveredPeripherals: [UUID: CBPeripheral] = [:]
    
    private override init() {
        super.init()
        self.centralManager = CBCentralManager(delegate: self, queue: .main)
    }
    
    func scanForTags() {
        guard bluetoothState == .poweredOn else {
            print("Bluetooth is not powered on")
            return
        }
        
        isScanning = true
        tags.removeAll()
        discoveredPeripherals.removeAll()
        
        centralManager.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        
        // Stop scanning after 10 seconds
        Task {
            try? await Task.sleep(for: .seconds(10))
            await MainActor.run {
                if self.isScanning {
                    self.stopScanning()
                }
            }
        }
    }
    
    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
    }
    
    func connect(to tag: BluetoothTag) {
        guard let peripheral = discoveredPeripherals[tag.id] else { return }
        
        if tag.isConnected {
            centralManager.cancelPeripheralConnection(peripheral)
        } else {
            centralManager.connect(peripheral, options: nil)
        }
    }
    
    // MARK: - CBCentralManagerDelegate
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        self.bluetoothState = central.state
        if central.state != .poweredOn {
            self.isScanning = false
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let name = peripheral.name ?? advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? "Unknown Tag"
        
        if discoveredPeripherals[peripheral.identifier] == nil {
            discoveredPeripherals[peripheral.identifier] = peripheral
            
            let newTag = BluetoothTag(
                id: peripheral.identifier,
                name: name,
                isConnected: false,
                batteryLevel: 1.0,
                peripheral: peripheral
            )
            
            tags.append(newTag)
        }
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        if let index = tags.firstIndex(where: { $0.id == peripheral.identifier }) {
            tags[index].isConnected = true
            peripheral.delegate = self
            peripheral.discoverServices(nil)
            
            // REAL-TIME: Enable background tracking for this tag
            LocationManager.shared.setTracking(true, for: peripheral.identifier)
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if let index = tags.firstIndex(where: { $0.id == peripheral.identifier }) {
            tags[index].isConnected = false
            
            // REAL-TIME: Stop background tracking for this tag
            LocationManager.shared.setTracking(false, for: peripheral.identifier)
        }
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        print("Failed to connect to \(peripheral.name ?? "device"): \(error?.localizedDescription ?? "unknown error")")
    }
}

//
//  AddTagView.swift
//  PetWatch
//

import SwiftUI
import SwiftData
#if os(iOS) && canImport(AccessorySetupKit)
import AccessorySetupKit
import UIKit
#endif
import CoreBluetooth

struct AddTagView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Pet.name) private var pets: [Pet]
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedPetID: PersistentIdentifier?
    @State private var selectedTechnology: RangingTechnology = .uwb
    @State private var customTagName: String = ""
    @State private var locationManager = LocationManager.shared
    
    // AccessorySetupKit Session
    #if os(iOS) && canImport(AccessorySetupKit)
    @State private var session = ASAccessorySession()
    #endif
    
    // Explicit guard to prevent auto-dismissing on existing pairings
    @State private var isSearchingForHardware = false
    
    // Optional pre-selected pet ID
    var preSelectedPetID: PersistentIdentifier?
    
    init(preSelectedPetID: PersistentIdentifier? = nil) {
        self.preSelectedPetID = preSelectedPetID
        _selectedPetID = State(initialValue: preSelectedPetID)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "sensor.tag.radiowaves.forward")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)
                        .padding(.top, 20)
                    
                    Text("Pair Your Tag")
                        .font(.title.bold())
                    
                    Text("PetWatch uses Apple's Find My technology to track your pets across millions of devices.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                
                // Pet Selection
                if !pets.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. Select a Pet")
                            .font(.headline)
                        
                        Picker("Pet", selection: $selectedPetID) {
                            ForEach(pets) { pet in
                                Text(pet.name).tag(Optional(pet.id))
                            }
                        }
                        .pickerStyle(.menu)
                        .buttonStyle(.bordered)
                    }
                    .padding(.horizontal)
                }
                
                // Ranging Technology Selection
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("2. Ranging Technology")
                            .font(.headline)
                        Spacer()
                        if !UnifiedRangingManager.shared.isUWBHardwareSupported {
                            Text("UWB Unavailable")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                    
                    Picker("Technology", selection: $selectedTechnology) {
                        ForEach(RangingTechnology.allCases) { tech in
                            Text(tech.rawValue).tag(tech)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)
                
                // Custom Tag Name
                VStack(alignment: .leading, spacing: 8) {
                    Text("3. Custom Tag Name (Optional)")
                        .font(.headline)
                    
                    TextField("e.g. Collar AirTag", text: $customTagName)
                        .textFieldStyle(.roundedBorder)
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Step 3: Single Unified "Find Nearby Tag" Action
                VStack(spacing: 16) {
                    Button {
                        startFindNearbyTag()
                    } label: {
                        HStack(spacing: 8) {
                            if BluetoothTagViewModel.shared.isScanning {
                                ProgressView()
                                    .tint(.white)
                                Text("Scanning Nearby...")
                            } else {
                                Image(systemName: "sensor.tag.radiowaves.forward.fill")
                                Text("Find Nearby Tag")
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedPetID == nil ? Color.gray : Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(selectedPetID == nil)
                    
                    // Discovered AirTags & Hardware Accessories List
                    if !BluetoothTagViewModel.shared.tags.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Discovered Nearby Tags")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            
                            ScrollView {
                                VStack(spacing: 8) {
                                    ForEach(BluetoothTagViewModel.shared.tags) { tag in
                                        Button {
                                            addDiscoveredTagToPet(tag)
                                        } label: {
                                            HStack(spacing: 12) {
                                                Image(systemName: tag.name.contains("AirTag") ? "airtag" : "tag.fill")
                                                    .font(.title2)
                                                    .foregroundStyle(tag.name.contains("AirTag") ? .purple : .blue)
                                                
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(tag.name)
                                                        .font(.subheadline.bold())
                                                    Text("Ready to link to pet")
                                                        .font(.caption2)
                                                        .foregroundStyle(.secondary)
                                                }
                                                
                                                Spacer()
                                                
                                                HStack(spacing: 4) {
                                                    Image(systemName: "plus.circle.fill")
                                                    Text("Link")
                                                }
                                                .font(.caption.bold())
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(Color.blue)
                                                .foregroundStyle(.white)
                                                .clipShape(Capsule())
                                            }
                                            .padding(12)
                                            .background(Color.blue.opacity(0.08))
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(maxHeight: 200)
                        }
                    }
                    
                    Text("Scans for nearby AirTags, Find My, and Bluetooth smart tags.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                .padding()
            }
            .navigationTitle("Find My Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                if selectedPetID == nil && !pets.isEmpty {
                    selectedPetID = pets.first?.id
                }
                
                // Auto-start scanning for nearby AirTags & BLE tags
                BluetoothTagViewModel.shared.scanForTags()
                
                // Ensure we have permission and are getting updates
                if locationManager.authorizationStatus == .notDetermined {
                    locationManager.requestAuthorization()
                } else {
                    locationManager.startTracking()
                }
                
                #if canImport(AccessorySetupKit)
                // Activate session to listen for accessory events
                session.activate(on: .main) { event in
                    handleAccessoryEvent(event)
                }
                #endif
            }
        }
    }
    
    private func startFindNearbyTag() {
        BluetoothTagViewModel.shared.scanForTags()
        presentAccessoryPicker()
    }
    
    // MARK: - AccessorySetupKit Logic
    
    #if os(iOS) && canImport(AccessorySetupKit)
    private func presentAccessoryPicker() {
        isSearchingForHardware = true
        // Create a discovery descriptor for Bluetooth tags
        let descriptor = ASDiscoveryDescriptor()
        
        // Find My accessories (like Chipolo Pop) use this service UUID
        // Setting at least one property is required to avoid the fatal error.
        descriptor.bluetoothServiceUUID = CBUUID(string: "FD44")
        
        let displayItem = ASPickerDisplayItem(
            name: "Pet Tag",
            productImage: UIImage(systemName: "tag.circle.fill")!,
            descriptor: descriptor
        )
        
        // Present the system-standard accessory picker
        session.showPicker(for: [displayItem]) { error in
            if let error = error {
                print("Picker failed: \(error.localizedDescription)")
            }
        }
    }
    
    private func handleAccessoryEvent(_ event: ASAccessoryEvent) {
        switch event.eventType {
        case .accessoryAdded, .accessoryChanged:
            // Only add the accessory if the user specifically started a search
            // This prevents auto-dismissing on already-paired tags found during activation
            if isSearchingForHardware, let accessory = event.accessory {
                addPairedAccessoryToPet(accessory)
            }
        case .pickerDidDismiss:
            print("Setup picker dismissed")
            isSearchingForHardware = false
        default:
            break
        }
    }
    
    private func addPairedAccessoryToPet(_ accessory: ASAccessory) {
        guard let petID = selectedPetID,
              let pet = pets.first(where: { $0.id == petID }) else { return }
        
        // Ensure we have a valid identifier for the accessory
        guard let identifier = accessory.bluetoothIdentifier else {
            print("Accessory has no bluetooth identifier, skipping.")
            return
        }
        
        // Prevent duplicate tags for the same accessory on this pet
        if pet.bluetoothTags.contains(where: { $0.identifier == identifier }) {
            print("ℹ️ Accessory \(accessory.displayName) already added to this pet. Not dismissing.")
            return
        }
        
        // Create the persistent model from the paired accessory
        let trimmedName = customTagName.trimmingCharacters(in: .whitespaces)
        let tagName = !trimmedName.isEmpty ? trimmedName : accessory.displayName

        let newTagModel = BluetoothTagModel(
            identifier: identifier,
            name: tagName,
            technology: selectedTechnology
        )
        
        // Find My tags automatically provide coordinates via the system
        // Here we capture the confirmed location from our manager
        if let currentCoord = locationManager.petLocation?.coordinate {
            newTagModel.latitude = currentCoord.latitude
            newTagModel.longitude = currentCoord.longitude
            newTagModel.lastUpdated = .now
        }
        
        // isTracking is true by default so it starts updating immediately
        newTagModel.isTracking = true
        
        modelContext.insert(newTagModel)
        pet.bluetoothTags.append(newTagModel)
        try? modelContext.save()
        
        dismiss()
    }
    
    private func addDiscoveredTagToPet(_ tag: BluetoothTag) {
        guard let petID = selectedPetID,
              let pet = pets.first(where: { $0.id == petID }) else { return }
        
        if pet.bluetoothTags.contains(where: { $0.identifier == tag.id }) { return }
        
        let trimmedName = customTagName.trimmingCharacters(in: .whitespaces)
        let defaultName = tag.name.contains("AirTag") ? "\(pet.name)'s AirTag" : tag.name
        let tagName = !trimmedName.isEmpty ? trimmedName : defaultName
        
        let newTagModel = BluetoothTagModel(
            identifier: tag.id,
            name: tagName,
            technology: selectedTechnology
        )
        
        if let currentCoord = locationManager.petLocation?.coordinate {
            newTagModel.latitude = currentCoord.latitude
            newTagModel.longitude = currentCoord.longitude
            newTagModel.lastUpdated = .now
        }
        
        newTagModel.isTracking = true
        
        modelContext.insert(newTagModel)
        pet.bluetoothTags.append(newTagModel)
        try? modelContext.save()
        
        dismiss()
    }
    #else
    private func presentAccessoryPicker() {
        print("AccessorySetupKit is not supported on this platform.")
    }
    #endif
}

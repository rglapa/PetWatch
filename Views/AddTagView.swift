//
//  AddTagView.swift
//  PetWatch
//

import SwiftUI
import SwiftData
import AccessorySetupKit
import CoreBluetooth

struct AddTagView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Pet.name) private var pets: [Pet]
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedPetID: PersistentIdentifier?
    @State private var locationManager = LocationManager.shared
    
    // AccessorySetupKit Session
    @State private var session = ASAccessorySession()
    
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
                
                Spacer()
                
                // Pairing Button (Modern AccessorySetupKit Flow)
                VStack(spacing: 12) {
                    Text("2. Connect Hardware")
                        .font(.headline)
                    
                    Button {
                        presentAccessoryPicker()
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Find Nearby Tag")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(selectedPetID == nil)
                    
                    if locationManager.petLocation == nil {
                        Text("Waiting for GPS lock...")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    
                    Text("Compatible with Chipolo and Find My tags.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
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
                
                // Ensure we have permission and are getting updates
                if locationManager.authorizationStatus == .notDetermined {
                    locationManager.requestAuthorization()
                } else {
                    locationManager.startTracking()
                }
                
                // Activate session to listen for accessory events
                session.activate(on: .main) { event in
                    handleAccessoryEvent(event)
                }
            }
        }
    }
    
    // MARK: - AccessorySetupKit Logic
    
    private func presentAccessoryPicker() {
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
            // Once the user selects a tag in the system picker, it's added here
            if let accessory = event.accessory {
                addPairedAccessoryToPet(accessory)
            }
        case .pickerDidDismiss:
            print("Setup picker dismissed")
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
            print("Accessory already added to this pet.")
            dismiss()
            return
        }
        
        // Create the persistent model from the paired accessory
        let newTagModel = BluetoothTagModel(
            identifier: identifier,
            name: accessory.displayName
        )
        
        // Find My tags automatically provide coordinates via the system
        // Here we capture the confirmed location from our manager
        if let currentCoord = locationManager.petLocation?.coordinate {
            newTagModel.latitude = currentCoord.latitude
            newTagModel.longitude = currentCoord.longitude
            newTagModel.lastUpdated = .now
        }
        
        // isTracking will be set to true by BluetoothTagViewModel when it connects
        newTagModel.isTracking = false
        
        pet.bluetoothTags.append(newTagModel)
        dismiss()
    }
}

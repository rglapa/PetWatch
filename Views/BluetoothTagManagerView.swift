//
//  BluetoothTagManagerView.swift
//  PetWatch
//

import SwiftUI
import CoreBluetooth
import SwiftData

struct BluetoothTagManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var pairedTags: [BluetoothTagModel]
    @Query(sort: \Pet.name) private var pets: [Pet]
    private var viewModel = BluetoothTagViewModel.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var tagToRename: BluetoothTagModel?
    @State private var editingTagName: String = ""
    @State private var showingRenameAlert = false
    
    var body: some View {
        NavigationStack {
            List {
                if viewModel.bluetoothState != .poweredOn && viewModel.bluetoothState != .unknown {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text("Bluetooth is powered off")
                                .font(.subheadline)
                        }
                    }
                }
                
                if !pairedTags.isEmpty {
                    Section("My Tags") {
                        ForEach(pairedTags) { tagModel in
                            let bluetoothTag = viewModel.tags.first(where: { $0.id == tagModel.identifier })
                            
                            HStack {
                                VStack(alignment: .leading) {
                                    HStack {
                                        Text(tagModel.name)
                                            .font(.headline)
                                        
                                        Button {
                                            tagToRename = tagModel
                                            editingTagName = tagModel.name
                                            showingRenameAlert = true
                                        } label: {
                                            Image(systemName: "pencil.circle.fill")
                                                .foregroundStyle(.blue)
                                                .font(.title3)
                                                .padding(4)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        
                                        // Unified Ranging Technology Badge
                                        HStack(spacing: 4) {
                                            Image(systemName: tagModel.rangingTechnology.iconName)
                                            Text(tagModel.rangingTechnology.rawValue)
                                        }
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.blue.opacity(0.12))
                                        .foregroundStyle(Color.blue)
                                        .clipShape(Capsule())
                                    }
                                    
                                    if let pet = tagModel.pet {
                                        Text("Pet: \(pet.name)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    HStack(spacing: 4) {
                                        Image(systemName: "antenna.radiowaves.left.and.right")
                                        Text(tagModel.isTracking ? "Tracking Active" : "Tracking Paused")
                                        
                                        if let last = tagModel.lastUpdated {
                                            Text("•")
                                            Text("Last seen: \(last.formatted(.relative(presentation: .named)))")
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(tagModel.isTracking ? .green : .secondary)
                                }
                                
                                Spacer()
                                
                                if let battery = bluetoothTag?.batteryLevel {
                                    HStack(spacing: 4) {
                                        Image(systemName: "battery.100")
                                        Text("\(Int(battery * 100))%")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                
                Section("Discovered Tags & AirTags") {
                    if viewModel.tags.isEmpty && !viewModel.isScanning {
                        ContentUnavailableView("No Tags Found", systemImage: "sensor.tag.radiowaves.forward.fill", description: Text("Tap scan to look for nearby tags."))
                    } else {
                        ForEach(viewModel.tags) { tag in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tag.name)
                                        .font(.headline)
                                    HStack(spacing: 4) {
                                        Image(systemName: tag.isConnected ? "link" : "link.badge.plus")
                                        Text(tag.isConnected ? "Connected" : "Discovered")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(tag.isConnected ? .green : .secondary)
                                }
                                
                                Spacer()
                                
                                if !pets.isEmpty {
                                    Menu {
                                        ForEach(pets) { pet in
                                            Button("Link to \(pet.name)") {
                                                linkTagToPet(tag, pet: pet)
                                            }
                                        }
                                    } label: {
                                        Text("Link to Pet")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color.blue)
                                            .foregroundStyle(.white)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Bluetooth Tags")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    if viewModel.isScanning {
                        ProgressView()
                    } else {
                        Button("Scan") {
                            viewModel.scanForTags()
                        }
                    }
                }
            }
            .onAppear {
                viewModel.scanForTags()
            }
            .alert("Rename Tag", isPresented: $showingRenameAlert) {
                TextField("Tag Name", text: $editingTagName)
                Button("Save") {
                    if let tag = tagToRename, !editingTagName.trimmingCharacters(in: .whitespaces).isEmpty {
                        tag.name = editingTagName.trimmingCharacters(in: .whitespaces)
                        try? modelContext.save()
                        print("✏️ Tag renamed to: \(tag.name)")
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Enter a custom name for this tag.")
            }
        }
    }
    
    private func linkTagToPet(_ tag: BluetoothTag, pet: Pet) {
        if pet.bluetoothTags.contains(where: { $0.identifier == tag.id }) { return }
        
        let newTag = BluetoothTagModel(
            identifier: tag.id,
            name: tag.name,
            technology: tag.name.contains("AirTag") ? .bleRSSI : .bleRSSI
        )
        newTag.isTracking = true
        if let currentCoord = LocationManager.shared.petLocation?.coordinate {
            newTag.latitude = currentCoord.latitude
            newTag.longitude = currentCoord.longitude
            newTag.lastUpdated = .now
        }
        
        modelContext.insert(newTag)
        pet.bluetoothTags.append(newTag)
        try? modelContext.save()
        
        print("✅ AirTag / Tag \(tag.name) linked to pet \(pet.name)")
    }
}

#Preview {
    BluetoothTagManagerView()
}

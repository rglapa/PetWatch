//
//  PetDataView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/9/26.
//

import SwiftUI
import SwiftData
import MapKit
import PhotosUI

struct PetDataView: View {
    @Environment(LocationManager.self) private var locationManager
    @Environment(\.modelContext) private var modelContext
    let pet: Pet
    @State private var selectedImage: UIImage?
    @State private var showingAddTag = false
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    // Photo Picker State
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedProfileItem: PhotosPickerItem?
    
    // Tag Rename & UWB State
    @State private var tagToRename: BluetoothTagModel?
    @State private var editingTagName: String = ""
    @State private var showingRenameAlert = false
    @State private var isPulsing: Bool = false
    
    var body: some View {
        // Accessing these here ensures the view redraws when location changes
        let _ = locationManager.petLocation
        let _ = locationManager.lastUpdate
        
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection
                
                if let uwbTag = pet.bluetoothTags.first(where: { $0.rangingTechnology.isUWB }) ?? pet.bluetoothTags.first {
                    uwbPrecisionFindingSection(for: uwbTag)
                }
                
                mapSection
                tagsSection
                photosSection
            }
            .padding()
        }
        .navigationTitle("Pet Details")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $selectedImage) { uiImage in
            FullScreenView(image: uiImage, selectedImage: $selectedImage)
        }
        .onAppear {
            LocationManager.shared.startTracking()
        }
        .onDisappear {
            LocationManager.shared.stopTracking()
        }
        .sheet(isPresented: $showingAddTag) {
            AddTagView(preSelectedPetID: pet.id)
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
            Text("Enter a custom name for this pet's tag.")
        }
        .onChange(of: selectedProfileItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        let newPicture = PetPicture(imageData: data)
                        modelContext.insert(newPicture)
                        pet.pictures.append(newPicture)
                        pet.mainPhoto = newPicture // Set as profile picture
                        try? modelContext.save()
                        selectedProfileItem = nil
                    }
                }
            }
        }
    }
    
    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading) {
                Text(pet.name)
                    .font(.largeTitle)
                    .bold()
                Text("\(pet.species) • \(pet.breed)")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            PhotosPicker(selection: $selectedProfileItem, matching: .images) {
                if let data = pet.mainPhoto?.imageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .shadow(radius: 4)
                } else {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.1))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "camera.fill")
                            .font(.title)
                            .foregroundStyle(.blue)
                    }
                }
            }
        }
    }
    
    private var mapSection: some View {
        VStack(alignment: .leading) {
            Text("Location")
                .font(.title3.bold())
            
            Map(position: $cameraPosition) {
                ForEach(pet.bluetoothTags) { tag in
                    tagMarker(for: tag)
                }
            }
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(alignment: .bottomTrailing) {
                if pet.bluetoothTags.isEmpty {
                    Text("No tags connected")
                        .font(.caption)
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .padding(10)
                }
            }
        }
    }
    
    private func uwbPrecisionFindingSection(for tag: BluetoothTagModel) -> some View {
        TimelineView(.animation) { timelineContext in
            let update = UnifiedRangingManager.shared.latestUpdates[tag.identifier]
            let distance = update?.distance ?? tag.distanceFromPhone
            let phoneLoc = locationManager.petLocation ?? CLLocation(latitude: 37.7749, longitude: -122.4194)
            let azimuthDegrees = calculatedBearing(from: phoneLoc, toTag: tag, date: timelineContext.date)
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "dot.radiowaves.left.and.right")
                            .foregroundStyle(.purple)
                        Text("UWB Precision Finding")
                            .font(.title3.bold())
                    }
                    Spacer()
                    
                    Text(distance < 2.0 ? "Arrived" : "Ranging Active")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(distance < 2.0 ? Color.green.opacity(0.15) : Color.purple.opacity(0.15))
                        .foregroundStyle(distance < 2.0 ? Color.green : Color.purple)
                        .clipShape(Capsule())
                }
                
                HStack(spacing: 20) {
                    // Spatial Direction Compass Arrow Dial
                    ZStack {
                        Circle()
                            .stroke(Color.purple.opacity(0.15), lineWidth: 8)
                            .frame(width: 84, height: 84)
                        
                        Circle()
                            .stroke(distance < 2.0 ? Color.green.opacity(0.4) : Color.purple.opacity(0.3), lineWidth: 2)
                            .scaleEffect(isPulsing ? 1.25 : 1.0)
                            .opacity(isPulsing ? 0.0 : 0.8)
                            .frame(width: 84, height: 84)
                            .onAppear {
                                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
                                    isPulsing = true
                                }
                            }
                        
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(distance < 2.0 ? .green : .purple)
                            .rotationEffect(.degrees(azimuthDegrees))
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tag.name)
                            .font(.headline)
                        
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", distance))
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(distance < 2.0 ? .green : .primary)
                            Text("meters away")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        Text(directionText(for: azimuthDegrees))
                            .font(.caption.bold())
                            .foregroundStyle(distance < 2.0 ? .green : .purple)
                    }
                    
                    Spacer()
                }
                .padding(14)
                .background(
                    LinearGradient(
                        colors: [distance < 2.0 ? Color.green.opacity(0.08) : Color.purple.opacity(0.08), Color.blue.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(distance < 2.0 ? Color.green.opacity(0.3) : Color.purple.opacity(0.2), lineWidth: 1)
                )
            }
        }
    }
    
    private func calculatedBearing(from phoneLoc: CLLocation, toTag tag: BluetoothTagModel, date: Date) -> Double {
        // 1. UWB live spatial update takes precedence
        if let update = UnifiedRangingManager.shared.latestUpdates[tag.identifier], let az = update.azimuth {
            return Double(az) * 180.0 / .pi
        }
        
        // 2. Stored/monitored live bearingAzimuth from LocationManager
        if let storedAzimuth = tag.bearingAzimuth {
            return (storedAzimuth * 180.0 / .pi).truncatingRemainder(dividingBy: 360.0)
        }
        
        // 3. Calculate geographic bearing between phone & tag GPS
        if let tagLat = tag.latitude, let tagLon = tag.longitude {
            let lat1 = phoneLoc.coordinate.latitude * .pi / 180.0
            let lon1 = phoneLoc.coordinate.longitude * .pi / 180.0
            let lat2 = tagLat * .pi / 180.0
            let lon2 = tagLon * .pi / 180.0
            
            let dLon = lon2 - lon1
            let y = sin(dLon) * cos(lat2)
            let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
            let radians = atan2(y, x)
            let degrees = radians * 180.0 / .pi
            return (degrees + 360.0).truncatingRemainder(dividingBy: 360.0)
        }
        
        // 4. Live continuous time rotation sweep for demo / unlocated tags
        let hash = Double(abs(tag.identifier.uuidString.hashValue) % 360)
        let timeRotation = date.timeIntervalSince1970.truncatingRemainder(dividingBy: 12.0) * (360.0 / 12.0)
        return (hash + timeRotation).truncatingRemainder(dividingBy: 360.0)
    }
    
    private func directionText(for degrees: Double) -> String {
        let normalized = (degrees.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        switch normalized {
        case 337.5...360, 0...22.5: return "Straight Ahead • Point phone forward"
        case 22.5...67.5: return "Slightly Right ↗"
        case 67.5...112.5: return "To Your Right ➔"
        case 112.5...157.5: return "Behind & Right ↘"
        case 157.5...202.5: return "Behind You ⬇"
        case 202.5...247.5: return "Behind & Left ↙"
        case 247.5...292.5: return "To Your Left ⬅"
        case 292.5...337.5: return "Slightly Left ↖"
        default: return "Ahead"
        }
    }
    
    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Bluetooth Tags")
                    .font(.title3.bold())
                Spacer()
                Button {
                    showingAddTag = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
            
            if pet.bluetoothTags.isEmpty {
                EmptyStatePlaceholder(
                    title: "No Tags",
                    systemImage: "sensor.tag.radiowaves.forward",
                    description: "Add a tracking tag to see your pet on the map."
                )
            } else {
                ForEach(pet.bluetoothTags) { tag in
                    tagRow(tag)
                }
            }
        }
    }
    
    private func tagRow(_ tag: BluetoothTagModel) -> some View {
        HStack {
            Image(systemName: tag.name.contains("AirTag") ? "airtag" : "tag.fill")
                .foregroundStyle(tag.name.contains("AirTag") ? .purple : .orange)
                .padding(8)
                .background((tag.name.contains("AirTag") ? Color.purple : Color.orange).opacity(0.1))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(tag.name)
                        .font(.headline)
                    
                    Button {
                        tagToRename = tag
                        editingTagName = tag.name
                        showingRenameAlert = true
                    } label: {
                        Image(systemName: "pencil.circle.fill")
                            .foregroundStyle(.blue)
                            .font(.title3)
                            .padding(4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                
                if let last = tag.lastUpdated {
                    Text("Last updated: \(last.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            
            if tag.latitude != nil {
                Image(systemName: "location.fill")
                    .foregroundStyle(.blue)
                    .font(.caption)
            }
            
            Button(role: .destructive) {
                deleteTag(tag)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .padding(.leading, 8)
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .contextMenu {
            Button {
                tagToRename = tag
                editingTagName = tag.name
                showingRenameAlert = true
            } label: {
                Label("Rename Tag", systemImage: "pencil")
            }
            
            Button(role: .destructive) {
                deleteTag(tag)
            } label: {
                Label("Delete Tag", systemImage: "trash")
            }
        }
    }
    
    private func deleteTag(_ tag: BluetoothTagModel) {
        withAnimation {
            modelContext.delete(tag)
            // Save is usually automatic but explicit save ensures map update
            try? modelContext.save()
        }
    }
    
    private var photosSection: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Photos")
                    .font(.title3.bold())
                Spacer()
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Image(systemName: "plus.circle.fill")
                }
                .onChange(of: selectedItem) { oldValue, newValue in
                    Task {
                        if let data = try? await newValue?.loadTransferable(type: Data.self) {
                            await MainActor.run {
                                let newPicture = PetPicture(imageData: data)
                                modelContext.insert(newPicture)
                                pet.pictures.append(newPicture)
                                if pet.mainPhoto == nil {
                                    pet.mainPhoto = newPicture
                                }
                                try? modelContext.save()
                                selectedItem = nil
                            }
                        }
                    }
                }
            }
            
            if pet.pictures.isEmpty {
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    EmptyStatePlaceholder(
                        title: "No Photos",
                        systemImage: "photo.badge.plus",
                        description: "Tap here to add a photo of \(pet.name)."
                    )
                }
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                    ForEach(pet.pictures) { picture in
                        if let uiImage = UIImage(data: picture.imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 80, height: 80)
                                .background(Color.gray.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(alignment: .topTrailing) {
                                    if pet.mainPhoto == picture {
                                        Image(systemName: "star.circle.fill")
                                            .foregroundStyle(.yellow)
                                            .background(.white)
                                            .clipShape(Circle())
                                            .padding(4)
                                    }
                                }
                                .onTapGesture {
                                    selectedImage = uiImage
                                }
                                .contextMenu {
                                    Button {
                                        pet.mainPhoto = picture
                                    } label: {
                                        Label("Set as Main Photo", systemImage: "star")
                                    }
                                    
                                    Button(role: .destructive) {
                                        deletePhoto(picture)
                                    } label: {
                                        Label("Delete Photo", systemImage: "trash")
                                    }
                                }
                        }
                    }
                }
            }
        }
    }
    
    private func deletePhoto(_ picture: PetPicture) {
        withAnimation {
            if pet.mainPhoto == picture {
                pet.mainPhoto = pet.pictures.first(where: { $0 != picture })
            }
            pet.pictures.removeAll(where: { $0.id == picture.id })
            modelContext.delete(picture)
        }
    }
    
    @MapContentBuilder
    private func tagMarker(for tag: BluetoothTagModel) -> some MapContent {
        if let lat = tag.latitude, let lon = tag.longitude {
            Annotation(tag.name, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon)) {
                Image(systemName: "pawprint.circle.fill")
                    .resizable()
                    .frame(width: 30, height: 30)
                    .foregroundStyle(.white)
                    .background(.orange)
                    .clipShape(Circle())
                    .shadow(radius: 2)
            }
        }
    }
}

// A more compact and reliable placeholder view for small slots
struct EmptyStatePlaceholder: View {
    let title: String
    let systemImage: String
    let description: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 30))
                .foregroundColor(.gray)
            
            VStack(spacing: 2) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct FullScreenView: View {
    let image: UIImage
    @Binding var selectedImage: UIImage?
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onTapGesture {
                    selectedImage = nil
                }
            
            Button {
                selectedImage = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundColor(.white)
                    .padding()
            }
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: Pet.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let samplePet = Pet.samples[0]
    container.mainContext.insert(samplePet)
    
    return NavigationStack {
        PetDataView(pet: samplePet)
    }
    .environment(LocationManager.shared)
    .modelContainer(container)
}

#Preview {
    PetDataView(pet: Pet(name: "", species: "", breed: ""))
}

#if os(iOS)
import UIKit

extension UIImage: @retroactive Identifiable {
    public var id: UIImage { self }
}
#endif

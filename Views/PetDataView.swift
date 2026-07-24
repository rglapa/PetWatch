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
    @Environment(\.modelContext) private var modelContext
    let pet: Pet
    @State private var selectedImage: UIImage?
    @State private var showingAddTag = false
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    // Photo Picker State
    @State private var selectedItem: PhotosPickerItem?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection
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
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading) {
            Text(pet.name)
                .font(.largeTitle)
                .bold()
            Text("\(pet.species) • \(pet.breed)")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var mapSection: some View {
        VStack(alignment: .leading) {
            Text("Location")
                .font(.title3.bold())
            
            Map(position: $cameraPosition) {
                ForEach(pet.bluetoothTags) { tag in
                    if let lat = tag.latitude, let lon = tag.longitude {
                        Marker(tag.name, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))
                            .tint(.orange)
                    }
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
            Image(systemName: "tag.fill")
                .foregroundStyle(.orange)
                .padding(8)
                .background(Color.orange.opacity(0.1))
                .clipShape(Circle())
            
            VStack(alignment: .leading) {
                Text(tag.name)
                    .font(.headline)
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
                                pet.pictures.append(newPicture)
                                if pet.mainPhoto == nil {
                                    pet.mainPhoto = newPicture
                                }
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
    .modelContainer(container)
}

#Preview {
    PetDataView(pet: Pet(name: "", species: "", breed: ""))
}

extension UIImage: @retroactive Identifiable {
    public var id: UIImage {self}
}

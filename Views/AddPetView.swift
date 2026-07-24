//
//  AddPetView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/12/26.
//

import SwiftUI
import SwiftData
import PhotosUI

struct AddPetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var species = ""
    @State private var breed = ""
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Pet Details") {
                    TextField("Name", text: $name)
                    TextField("Species", text: $species)
                    TextField("Breed", text: $breed)
                }
                
                Section("Photo") {
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        if let selectedImageData, let uiImage = UIImage(data: selectedImageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            ContentUnavailableView("No Photo Selected", systemImage: "photo.badge.plus")
                        }
                    }
                    .onChange(of: selectedItem) { oldValue, newValue in
                        Task {
                            if let data = try? await newValue?.loadTransferable(type: Data.self) {
                                selectedImageData = data
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add Pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        savePet()
                    }
                    .disabled(name.isEmpty || species.isEmpty)
                }
            }
        }
    }
    
    private func savePet() {
        let newPet = Pet(name: name, species: species, breed: breed)
        if let selectedImageData {
            let photo = PetPicture(imageData: selectedImageData)
            newPet.pictures.append(photo)
            newPet.mainPhoto = photo
        }
        modelContext.insert(newPet)
        dismiss()
    }
}

#Preview {
    AddPetView()
        .modelContainer(for: Pet.self, inMemory: true)
}

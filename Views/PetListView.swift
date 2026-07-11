//
//  PetListView.swift
//  PetWatch
//
//  Created by Gemini on 7/9/26.
//

import SwiftUI
import SwiftData

struct PetListView: View {
    @Query(sort: \Pet.name) private var pets: [Pet]
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(pets) { pet in
                    NavigationLink(destination: PetDataView(pet: pet)) {
                        HStack(spacing: 12) {
                            if let firstPicture = pet.pictures.first,
                               let uiImage = UIImage(data: firstPicture.imageData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 50, height: 50)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(width: 50, height: 50)
                                    .overlay {
                                        Image(systemName: "pawprint.fill")
                                            .foregroundColor(.gray)
                                    }
                            }
                            
                            VStack(alignment: .leading) {
                                Text(pet.name)
                                    .font(.headline)
                                Text("\(pet.species) • \(pet.breed)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Pets")
            .overlay {
                if pets.isEmpty {
                    ContentUnavailableView(
                        "No Pets Yet",
                        systemImage: "pawprint",
                        description: Text("Your pets will appear here once you add them.")
                    )
                }
            }
        }
    }
}

#Preview {
    PetListView()
        .modelContainer(for: Pet.self, inMemory: true)
}

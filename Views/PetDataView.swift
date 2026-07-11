//
//  PetDataView.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/9/26.
//

import SwiftUI
import SwiftData

struct PetDataView: View {
    let pet: Pet
    @State private var selectedImage: UIImage?
    
    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 8)
    ]
    
    var body: some View {
        
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(pet.name)
                    .font(.largeTitle)
                    .bold()
                
                if pet.pictures.isEmpty {
                    ContentUnavailableView(
                        "No Photos",
                        systemImage: "photo.on.rectangle",
                        description: Text("This pet doesn't have any photos yet.")
                    )
                    .padding(.top, 40)
                } else {
                    
                        ForEach(pet.pictures) { picture in
                            if let uiImage = UIImage(data: picture.imageData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxWidth: .infinity, maxHeight: 500)
                                    .aspectRatio(1, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .onTapGesture {
                                        selectedImage = uiImage
                                    }
                            } else {
                                Color.gray
                                    .aspectRatio(1, contentMode: .fill)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay {
                                        Image(systemName: "photo")
                                            .foregroundColor(.white)
                                    }
                            }
                        }
                }
            }
            .padding()
        }
        .navigationTitle("Pet Details")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $selectedImage) { uiImage in
            FullScreenView(image: uiImage, selectedImage: $selectedImage)
        }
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
    
    // Add a dummy photo for preview if needed
    // let dummyData = UIImage(systemName: "pawprint.fill")!.pngData()!
    // samplePet.pictures.append(PetPicture(imageData: dummyData))
    
    return NavigationStack {
        PetDataView(pet: samplePet)
    }
    .modelContainer(container)
}
extension UIImage: @retroactive Identifiable {
    public var id: UIImage {self}
}

//
//  PetIconView.swift
//  PetWatch
//

import SwiftUI
import SwiftData

struct PetIconView: View {
    let pet: Pet
    @Binding var currentDetent: PresentationDetent
    @Environment(\.dismiss) private var dismiss
    
    @State private var navigateToDetails = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Pet Photo
                if let imageData = pet.mainPhoto?.imageData ?? pet.pictures.first?.imageData,
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.blue.opacity(0.2), lineWidth: 3))
                        .shadow(radius: 3)
                } else {
                    Circle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "pawprint.fill")
                                .font(.system(size: 30))
                                .foregroundColor(.gray)
                        )
                }
                
                VStack(spacing: 4) {
                    Text(pet.name)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    
                    Text("\(pet.species) • \(pet.breed)")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                
                // Quick Info Grid
                HStack(spacing: 16) {
                    InfoCard(title: "Photos", value: "\(pet.pictures.count)", icon: "photo.stack")
                    InfoCard(title: "Tags", value: "\(pet.bluetoothTags.count)", icon: "sensor.tag.radiowaves.forward")
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Full Profile Button
                Button {
                    currentDetent = .large
                    navigateToDetails = true
                } label: {
                    HStack {
                        Text("View Full Profile")
                        Image(systemName: "chevron.right")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
                .navigationDestination(isPresented: $navigateToDetails) {
                    PetDataView(pet: pet)
                }
            }
            .padding(.top, 20)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .font(.title2)
                    }
                }
            }
        }
    }
}

struct InfoCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
            
            Text(value)
                .font(.headline)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    let container = try! ModelContainer(for: Pet.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let samplePet = Pet.samples[0]
    container.mainContext.insert(samplePet)
    
    return PetIconView(pet: samplePet, currentDetent: .constant(.medium))
        .modelContainer(container)
}

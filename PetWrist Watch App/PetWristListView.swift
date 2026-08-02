//
//  PetWristListView.swift
//  PetWrist Watch App
//

import SwiftUI
import SwiftData

struct PetWristListView: View {
    @Query(sort: \Pet.name) private var pets: [Pet]
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        NavigationStack {
            List {
                if pets.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "pawprint.circle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.blue)
                        
                        Text("PetWrist")
                            .font(.headline)
                        
                        Text("Add pets on your iPhone to view them on Apple Watch.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 12)
                } else {
                    Section("My Pets (\(pets.count))") {
                        ForEach(pets) { pet in
                            NavigationLink(destination: PetWristDetailView(pet: pet)) {
                                petRow(pet)
                            }
                        }
                    }
                }
            }
            .navigationTitle("PetWrist")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                seedSampleDataIfNeeded()
            }
        }
    }
    
    private func petRow(_ pet: Pet) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.15))
                    .frame(width: 36, height: 36)
                
                Image(systemName: pet.species.lowercased() == "cat" ? "cat.fill" : "pawprint.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(pet.name)
                    .font(.headline)
                
                if let tag = pet.bluetoothTags.first {
                    TimelineView(.periodic(from: .now, by: 1.0)) { _ in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(tag.distanceFromPhone < 3.0 ? Color.green : Color.blue)
                                .frame(width: 6, height: 6)
                            Text(String(format: "%.1fm away", tag.distanceFromPhone))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("\(pet.species)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
    
    private func seedSampleDataIfNeeded() {
        if pets.isEmpty {
            for sample in Pet.samples {
                modelContext.insert(sample)
            }
            try? modelContext.save()
        }
    }
}

#Preview {
    PetWristListView()
        .modelContainer(for: [Pet.self, PetPicture.self, BluetoothTagModel.self], inMemory: true)
}

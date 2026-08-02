//
//  PetWristDetailView.swift
//  PetWrist Watch App
//

import SwiftUI
import SwiftData
import MapKit

struct PetWristDetailView: View {
    let pet: Pet
    @Environment(\.modelContext) private var modelContext
    @State private var dataManager = PetWristDataManager.shared
    
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Pet Avatar & Header
                VStack(spacing: 4) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.15))
                            .frame(width: 52, height: 52)
                        
                        Image(systemName: pet.species.lowercased() == "cat" ? "cat.fill" : "pawprint.fill")
                            .font(.title2)
                            .foregroundStyle(.blue)
                    }
                    
                    Text(pet.name)
                        .font(.title3.bold())
                    
                    Text("\(pet.species) • \(pet.breed)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                
                // Location Map Preview & Button
                if let tag = pet.bluetoothTags.first {
                    NavigationLink(destination: PetWristMapView(pet: pet, tag: tag)) {
                        VStack(spacing: 6) {
                            HStack {
                                Image(systemName: "location.fill")
                                    .foregroundStyle(.blue)
                                Text("Map Location")
                                    .font(.caption.bold())
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            
                            HStack {
                                Text(String(format: "%.1fm away", tag.distanceFromPhone))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundStyle(tag.distanceFromPhone < 3.0 ? .green : .blue)
                                Spacer()
                                
                                Text(tag.rangingTechnology.rawValue)
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.15))
                                    .foregroundStyle(.blue)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(10)
                        .background(Color.gray.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    
                    // Hardware & Battery Status Card
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: tag.name.contains("AirTag") ? "airtag" : "sensor.tag.radiowaves.forward.fill")
                                .foregroundStyle(.purple)
                            Text(tag.name)
                                .font(.caption.bold())
                                .lineLimit(1)
                        }
                        
                        HStack {
                            Label("100% Battery", systemImage: "battery.100")
                                .font(.caption2)
                                .foregroundStyle(.green)
                            Spacer()
                            if let last = tag.lastUpdated {
                                Text(last.formatted(.relative(presentation: .named)))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(10)
                    .background(Color.gray.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    // Ping Action Button
                    Button {
                        dataManager.pingTag(tag)
                    } label: {
                        HStack {
                            if dataManager.isPingingTag {
                                ProgressView()
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "speaker.wave.2.fill")
                            }
                            Text(dataManager.isPingingTag ? "Pinging..." : "Play Sound")
                        }
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    
                    if let msg = dataManager.pingMessage {
                        Text(msg)
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "sensor.tag.radiowaves.forward")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        Text("No Tag Connected")
                            .font(.caption.bold())
                        Text("Pair a tag on iPhone to see live location")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    let pet = Pet(name: "Buddy", species: "Dog", breed: "Golden Retriever")
    let tag = BluetoothTagModel(identifier: UUID(), name: "Buddy's AirTag")
    tag.latitude = 37.7749
    tag.longitude = -122.4194
    tag.distanceFromPhone = 2.4
    pet.bluetoothTags.append(tag)
    
    return PetWristDetailView(pet: pet)
}

//
//  PetWristMapView.swift
//  PetWrist Watch App
//

import SwiftUI
import MapKit
import SwiftData

struct PetWristMapView: View {
    let pet: Pet
    let tag: BluetoothTagModel
    
    @State private var position: MapCameraPosition
    
    init(pet: Pet, tag: BluetoothTagModel) {
        self.pet = pet
        self.tag = tag
        
        let center = CLLocationCoordinate2D(
            latitude: tag.latitude ?? 37.7749,
            longitude: tag.longitude ?? -122.4194
        )
        _position = State(initialValue: .region(
            MKCoordinateRegion(
                center: center,
                span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
            )
        ))
    }
    
    var body: some View {
        TimelineView(.animation) { _ in
            Map(position: $position) {
                Annotation(pet.name, coordinate: tagCoordinate) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.3))
                            .frame(width: 32, height: 32)
                        
                        Image(systemName: tag.name.contains("AirTag") ? "airtag" : "pawprint.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .shadow(radius: 2)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: 2) {
                    Text(pet.name)
                        .font(.footnote.bold())
                    Text(String(format: "%.1fm away", tag.distanceFromPhone))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .padding(.bottom, 6)
            }
        }
        .navigationTitle(pet.name)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var tagCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: tag.latitude ?? 37.7749,
            longitude: tag.longitude ?? -122.4194
        )
    }
}

#Preview {
    let pet = Pet(name: "Buddy", species: "Dog", breed: "Golden Retriever")
    let tag = BluetoothTagModel(identifier: UUID(), name: "Buddy's AirTag")
    tag.latitude = 37.7749
    tag.longitude = -122.4194
    tag.distanceFromPhone = 2.4
    
    return PetWristMapView(pet: pet, tag: tag)
}

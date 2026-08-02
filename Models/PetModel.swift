//
//  PetModel.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/9/26.
//

import Foundation
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

@Model
final class Pet {
    var name: String
    var species: String
    var breed: String
    
    // Automatically handles the group of pictures
    // .cascade ensures the pictures are deleted if the pet is deleted
    @Relationship(deleteRule: .cascade)
    var pictures: [PetPicture] = []
    
    @Relationship(deleteRule: .cascade)
    var bluetoothTags: [BluetoothTagModel] = []
    
    var mainPhoto: PetPicture?
    
    init(name: String, species: String, breed: String) {
        self.name = name
        self.species = species
        self.breed = breed
    }
}

extension Pet {
    private static func imageData(for resource: String) -> Data? {
        if let url = Bundle.main.url(forResource: resource, withExtension: "jpg") ?? Bundle.main.url(forResource: resource, withExtension: "jpg", subdirectory: "SampleImages"),
           let data = try? Data(contentsOf: url) {
            return data
        }
        #if canImport(UIKit)
        if let image = UIImage(named: resource), let data = image.jpegData(compressionQuality: 0.8) {
            return data
        }
        #endif
        return nil
    }
    
    static var samples: [Pet] {
        let buddy = Pet(name: "Buddy", species: "Dog", breed: "Golden Retriever")
        if let data = imageData(for: "golden_retriever") {
            let p1 = PetPicture(imageData: data)
            let p2 = PetPicture(imageData: data)
            buddy.pictures.append(p1)
            buddy.pictures.append(p2)
            buddy.mainPhoto = p1
        }
        buddy.bluetoothTags.append(BluetoothTagModel(identifier: UUID(), name: "Buddy's Collar"))
        if let tag = buddy.bluetoothTags.first {
            tag.latitude = 37.7749
            tag.longitude = -122.4194
            tag.lastUpdated = .now
        }
        
        let charlie = Pet(name: "Charlie", species: "Dog", breed: "Beagle")
        if let data = imageData(for: "beagle") {
            let photo = PetPicture(imageData: data)
            charlie.pictures.append(photo)
            charlie.mainPhoto = photo
        }
        charlie.bluetoothTags.append(BluetoothTagModel(identifier: UUID(), name: "Charlie's Tag"))
        
        let max = Pet(name: "Max", species: "Dog", breed: "German Shepherd")
        if let data = imageData(for: "german_shepherd") {
            let photo = PetPicture(imageData: data)
            max.pictures.append(photo)
            max.mainPhoto = photo
        }
        
        let bella = Pet(name: "Bella", species: "Dog", breed: "French Bulldog")
        if let data = imageData(for: "french_bulldog") {
            let photo = PetPicture(imageData: data)
            bella.pictures.append(photo)
            bella.mainPhoto = photo
        }
        
        let lucy = Pet(name: "Lucy", species: "Dog", breed: "Poodle")
        if let data = imageData(for: "poodle") {
            let photo = PetPicture(imageData: data)
            lucy.pictures.append(photo)
            lucy.mainPhoto = photo
        }
        
        return [buddy, charlie, max, bella, lucy]
    }
}

@Model
final class PetPicture {
    var dateTaken: Date
    
    // Use .externalStorage for image data to keep the database
    // performance fast and the file size small.
    @Attribute(.externalStorage)
    var imageData: Data
    
    var pet: Pet?
    
    init (imageData: Data, dateTaken: Date = .now) {
        self.imageData = imageData
        self.dateTaken = dateTaken
    }
}

@Model
final class PetOwner {
    
    var name: String
    var age: Int
    
    init(name: String, age: Int) {
        self.name = name
        self.age = age
    }
    
}
@Model
final class BluetoothTagModel {
    var identifier: UUID
    var name: String
    var latitude: Double?
    var longitude: Double?
    var lastUpdated: Date?
    var isTracking: Bool = true // Default to true so tags update automatically
    var distanceFromPhone: Double = 5.0 // Distance in meters (simulated or ToF)
    var tagTypeRawValue: String = "BLE RSSI"
    var bearingAzimuth: Double? // Azimuth angle in radians for UWB directional tracking
    
    var pet: Pet?
    
    var rangingTechnology: RangingTechnology {
        get { RangingTechnology(rawValue: tagTypeRawValue) ?? .bleRSSI }
        set { tagTypeRawValue = newValue.rawValue }
    }
    
    init(identifier: UUID, name: String, technology: RangingTechnology = .bleRSSI) {
        self.identifier = identifier
        self.name = name
        self.tagTypeRawValue = technology.rawValue
    }
}


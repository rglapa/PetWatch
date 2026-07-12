//
//  PetModel.swift
//  PetWatch
//
//  Created by Ruben Glapa on 7/9/26.
//

import Foundation
import SwiftData

@Model
final class Pet {
    var name: String
    var species: String
    var breed: String
    
    // Automatically handles the group of pictures
    // .cascade ensures the pictures are deleted if the pet is deleted
    @Relationship(deleteRule: .cascade)
    var pictures: [PetPicture] = []
    
    init(name: String, species: String, breed: String) {
        self.name = name
        self.species = species
        self.breed = breed
    }
}

extension Pet {
    private static func imageData(for resource: String) -> Data? {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "jpg") else { return nil }
        return try? Data(contentsOf: url)
    }
    
    static var samples: [Pet] {
        let buddy = Pet(name: "Buddy", species: "Dog", breed: "Golden Retriever")
        if let data = imageData(for: "golden_retriever") {
            buddy.pictures.append(PetPicture(imageData: data))
        }
        
        let charlie = Pet(name: "Charlie", species: "Dog", breed: "Beagle")
        if let data = imageData(for: "beagle") {
            charlie.pictures.append(PetPicture(imageData: data))
        }
        
        let max = Pet(name: "Max", species: "Dog", breed: "German Shepherd")
        if let data = imageData(for: "german_shepherd") {
            max.pictures.append(PetPicture(imageData: data))
        }
        
        let bella = Pet(name: "Bella", species: "Dog", breed: "French Bulldog")
        if let data = imageData(for: "french_bulldog") {
            bella.pictures.append(PetPicture(imageData: data))
        }
        
        let lucy = Pet(name: "Lucy", species: "Dog", breed: "Poodle")
        if let data = imageData(for: "poodle") {
            lucy.pictures.append(PetPicture(imageData: data))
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

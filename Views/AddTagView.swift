//
//  AddTagView.swift
//  PetWatch
//

import SwiftUI
import CoreBluetooth

struct AddTagView: View {
    @State private var viewModel = BluetoothTagViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                // Header & Animation Area
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .stroke(Color.blue.opacity(0.2), lineWidth: 2)
                            .frame(width: 120, height: 120)
                        
                        if viewModel.isScanning {
                            Circle()
                                .stroke(Color.blue, lineWidth: 2)
                                .frame(width: 120, height: 120)
                                .scaleEffect(viewModel.isScanning ? 1.5 : 1.0)
                                .opacity(viewModel.isScanning ? 0 : 1)
                                .animation(.easeOut(duration: 1.5).repeatForever(autoreverses: false), value: viewModel.isScanning)
                        }
                        
                        Image(systemName: "sensor.tag.radiowaves.forward")
                            .font(.system(size: 40))
                            .foregroundStyle(.blue)
                    }
                    .padding(.top, 20)
                    
                    Text(viewModel.isScanning ? "Searching for Tags..." : "Add a New Tag")
                        .font(.title2.bold())
                    
                    Text("Make sure your pet's tag is turned on and nearby.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                
                // Discovered Tags List
                List {
                    if viewModel.tags.isEmpty {
                        if !viewModel.isScanning {
                            Section {
                                Button {
                                    viewModel.scanForTags()
                                } label: {
                                    HStack {
                                        Spacer()
                                        Text("Scan for Nearby Tags")
                                            .fontWeight(.semibold)
                                        Spacer()
                                    }
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    } else {
                        Section("Discovered Tags") {
                            ForEach(viewModel.tags) { tag in
                                HStack {
                                    Image(systemName: "tag.fill")
                                        .foregroundStyle(.blue)
                                        .padding(8)
                                        .background(Color.blue.opacity(0.1))
                                        .clipShape(Circle())
                                    
                                    VStack(alignment: .leading) {
                                        Text(tag.name)
                                            .font(.headline)
                                        Text(tag.isConnected ? "Ready to Pair" : "Available")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Button("Add") {
                                        viewModel.connect(to: tag)
                                        // In a real app, this would also save the tag to the user's pets
                                        dismiss()
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .clipShape(Capsule())
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("New Tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    if viewModel.isScanning {
                        Button("Stop") {
                            viewModel.stopScanning()
                        }
                    }
                }
            }
            .onAppear {
                viewModel.scanForTags()
            }
        }
    }
}

#Preview {
    AddTagView()
}

//
//  BluetoothTagManagerView.swift
//  PetWatch
//

import SwiftUI
import CoreBluetooth

struct BluetoothTagManagerView: View {
    @State private var viewModel = BluetoothTagViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                if viewModel.bluetoothState != .poweredOn && viewModel.bluetoothState != .unknown {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text("Bluetooth is powered off")
                                .font(.subheadline)
                        }
                    }
                }
                
                Section("Discovered Tags") {
                    if viewModel.tags.isEmpty && !viewModel.isScanning {
                        ContentUnavailableView("No Tags Found", systemImage: "sensor.tag.radiowaves.forward.fill", description: Text("Tap scan to look for nearby tags."))
                    } else {
                        ForEach(viewModel.tags) { tag in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(tag.name)
                                        .font(.headline)
                                    HStack(spacing: 4) {
                                        Image(systemName: tag.isConnected ? "link" : "link.badge.plus")
                                        Text(tag.isConnected ? "Connected" : "Disconnected")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(tag.isConnected ? .green : .secondary)
                                }
                                
                                Spacer()
                                
                                if tag.isConnected {
                                    HStack(spacing: 4) {
                                        Image(systemName: "battery.100")
                                        Text("\(Int(tag.batteryLevel * 100))%")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                                
                                Button(tag.isConnected ? "Disconnect" : "Connect") {
                                    viewModel.connect(to: tag)
                                }
                                .buttonStyle(.bordered)
                                .tint(tag.isConnected ? .red : .blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Bluetooth Tags")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    if viewModel.isScanning {
                        ProgressView()
                    } else {
                        Button("Scan") {
                            viewModel.scanForTags()
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    BluetoothTagManagerView()
}

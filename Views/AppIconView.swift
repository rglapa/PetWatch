//
//  AppIconView.swift
//  PetWatch
//

import SwiftUI

struct AppIconView: View {
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            
            ZStack {
                // Background to ensure no transparency in corners
                Color.white
                
                // Dog Image (Full Background)
                Image("beagle")
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipped()
                
                // Dark Overlay for readability
                Color.black.opacity(0.3)
                
                // Watch Face Border (Touching the edges)
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.6), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: size * 0.02
                    )
                    .padding(size * 0.01)
                
                // Watch Tick Marks
                ForEach(0..<12) { tick in
                    Rectangle()
                        .fill(tick % 3 == 0 ? Color.white : Color.white.opacity(0.5))
                        .frame(width: size * 0.015, height: tick % 3 == 0 ? size * 0.06 : size * 0.04)
                        .offset(y: -size * 0.42)
                        .rotationEffect(.degrees(Double(tick) * 30))
                }
                
                // Hands
                // Hour Hand
                Capsule()
                    .fill(.white)
                    .frame(width: size * 0.04, height: size * 0.25)
                    .offset(y: -size * 0.125)
                    .rotationEffect(.degrees(30))
                    .shadow(radius: size * 0.01)
                
                // Minute Hand
                Capsule()
                    .fill(.white)
                    .frame(width: size * 0.03, height: size * 0.4)
                    .offset(y: -size * 0.2)
                    .rotationEffect(.degrees(150))
                    .shadow(radius: size * 0.01)
                
                // Second Hand
                Capsule()
                    .fill(.orange)
                    .frame(width: size * 0.015, height: size * 0.45)
                    .offset(y: -size * 0.225)
                    .rotationEffect(.degrees(280))
                
                // Center Pin
                Circle()
                    .fill(.orange)
                    .frame(width: size * 0.06, height: size * 0.06)
                    .overlay(
                        Circle()
                            .stroke(Color.black.opacity(0.5), lineWidth: 1)
                        
                    )
            }
            .frame(width: size, height: size)
            .position(center)
            .clipShape(Circle())
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

#Preview {
    AppIconView()
        .frame(width: 200, height: 200)
        .padding()
}

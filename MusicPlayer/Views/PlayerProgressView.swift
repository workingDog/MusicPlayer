//
//  PlayerProgressView.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/28.
//
import SwiftUI
import AVFoundation
import MediaPlayer


struct PlayerProgressView: View {
    @Environment(PlayerManager.self) var playerManager
    @Environment(ColorsModel.self) var colorsModel
    
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            PlayerProgressBar(progress: playerManager.progress)
                .frame(height: 65)
                .padding(7)
        }
    }
    
}

struct PlayerProgressBar: View {
    @Environment(ColorsModel.self) var colorsModel
    @Environment(PlayerManager.self) var playerManager
    
    @State private var dragProgress: Double?
    
    var progress: Double
    
    var displayedProgress: Double {
        dragProgress ?? progress
    }
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 10) {
                
                Text(formatTime(displayedProgress * playerManager.duration))
                    .font(.title2.monospacedDigit())
                
                ZStack(alignment: .leading) {
                    Capsule() // Background track
                        .fill(.gray.opacity(0.3))
                    
                    Capsule() // Filled portion
                        .fill(colorsModel.sliderColor)
                        .frame(width: geometry.size.width * displayedProgress)
     
                    ZStack { // Thumb
                        Circle().fill(colorsModel.sliderColor)
                        Image(systemName: "arrow.left.and.right")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.primary)
                    }
                    .frame(width: 50, height: 50)
                    .offset(x: geometry.size.width * displayedProgress - 5)
                    .gesture(DragGesture(minimumDistance: 5)
                        .onChanged { value in
                            let x = min(max(0, value.location.x), geometry.size.width)
                            dragProgress = x / geometry.size.width
                        }
                        .onEnded { _ in
                            guard let dragProgress else { return }
                            playerManager.seek(to: dragProgress * playerManager.duration)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                self.dragProgress = nil
                            }
                        }
                    )
                }
            }
        }
    }
    
    func formatTime(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
    
}

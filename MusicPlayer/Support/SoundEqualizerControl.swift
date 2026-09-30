//
//  SoundEqualizerView.swift
//  Musak
//
//  Created by Ringo Wathelet on 2026/09/28.
//
import SwiftUI


struct SoundEqualizerControl: View {
    @Environment(PlayerManager.self) private var playerManager
    
    
    var body: some View {
        @Bindable var playerManager = playerManager
        ZStack {
            AppBackground().ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    
                    Text("Preset").font(.title2).padding(.bottom, 5)
                    Picker("", selection: $playerManager.selectedPreset) {
                        ForEach(Preset.allCases) { preset in
                            Text(preset.rawValue).tag(preset)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 360)
                    .padding(.bottom, 10)
                    
                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(playerManager.audio.bands) { band in
                            VStack(spacing: 8) {
                                HStack {
                                    Text(formatFrequency(band.frequency)).font(.caption2)
                                    
                                    Slider(value: Binding(
                                        get: { playerManager.audio.bands[band.id].gain },
                                        set: { newValue in
                                            playerManager.audio.setGain(newValue, at: band.id)
                                        }
                                    ),
                                           in: -12...12,
                                           step: 0.5
                                    )
                                    .frame(width: 330, height: 40)
                                }
                                
                                Text("\(band.gain, specifier: "%.1f") dB")
                                    .font(.caption2)
                                    .monospacedDigit()
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    
                }  // VStack
            }
        }
    }
    
    private func formatFrequency(_ frequency: Float) -> String {
        if frequency >= 1_000 {
            return "\(Int(frequency / 1_000)) kHz"
        } else {
            return "\(Int(frequency)) Hz"
        }
    }
}


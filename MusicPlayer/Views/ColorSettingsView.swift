//
//  ColorSettingsView.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/02.
//
import SwiftUI
import CoreLocation


struct ColorSettingsView: View {
    @Environment(ColorsModel.self) var colorsModel
    
    let size: CGFloat = 45
    
    var body: some View {
        @Bindable var colorsModel = colorsModel
        
        ScrollView {
            VStack(spacing: 25) {
                HStack {
                    Text("Controls ")
                    Image(systemName: "playpause.fill")
                        .font(.title)
                        .foregroundStyle(colorsModel.controlColor)
                        .frame(width: size, height: size)
                        .overlay {
                            ColorPicker("", selection: $colorsModel.controlColor)
                                .labelsHidden()
                                .colorMultiply(.clear)
                        }
                    Spacer()
                }
                HStack {
                    Text("Equalizer ")
                    Image(systemName: "waveform.mid")
                        .font(.title)
                        .foregroundStyle(colorsModel.equaliserColor)
                        .frame(width: size, height: size)
                        .overlay {
                            ColorPicker("", selection: $colorsModel.equaliserColor)
                                .labelsHidden()
                                .colorMultiply(.clear)
                        }
                    Spacer()
                }
                HStack {
                    Text("Playback progress ")
                    ZStack(alignment: .leading) {
                        Capsule().fill(.gray.opacity(0.25))
                        Capsule().fill(colorsModel.sliderColor)
                            .frame(width: (size * 2) * 0.6)
                    }
                    .frame(width: size * 2, height: size / 2)
                    .overlay {
                        ColorPicker("", selection: $colorsModel.sliderColor)
                            .labelsHidden()
                            .colorMultiply(.clear)
                    }
                    Spacer()
                }
                HStack {
                    Text("Ticks ")
                    Image(systemName: "checkmark.circle")
                        .font(.title)
                        .foregroundStyle(colorsModel.tickmarkColor)
                        .frame(width: size, height: size)
                        .overlay {
                            ColorPicker("", selection: $colorsModel.tickmarkColor)
                                .labelsHidden()
                                .colorMultiply(.clear)
                        }
                    Spacer()
                }
                HStack {
                    Text("Playlist background ")
                    Image(systemName: "list.bullet")
                        .font(.title)
                        .foregroundStyle(colorsModel.itembackColor)
                        .frame(width: size, height: size)
                        .overlay {
                            ColorPicker("", selection: $colorsModel.itembackColor)
                                .labelsHidden()
                                .colorMultiply(.clear)
                        }
                    Spacer()
                }
                HStack {
                    Text("Playlist text ")
                    Image(systemName: "textformat.characters.dottedunderline")
                        .font(.title)
                        .foregroundStyle(colorsModel.textColor)
                        .frame(width: size, height: size)
                        .overlay {
                            ColorPicker("", selection: $colorsModel.textColor)
                                .labelsHidden()
                                .colorMultiply(.clear)
                        }
                    Spacer()
                }
            }
        }
    }
    
}


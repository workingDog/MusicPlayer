//
//  SongPlayerView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import AVFoundation
import MediaPlayer
import UIKit


struct SongPlayerView: View {
    @Environment(PlayerManager.self) var playerManager
    @Environment(ColorsModel.self) var colorsModel
    
    let size: CGFloat = 50.0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Spacer()
                Button {
                    playerManager.jumpBack()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: size, weight: .bold))
                        .foregroundStyle(colorsModel.controlColor)
                        .frame(width: 90, height: 60)
                }
                .background(.thickMaterial, in: Capsule())
                Spacer()
                Button {
                    playerManager.togglePlayback()
                } label: {
                    Image(systemName: playerManager.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: size, weight: .bold))
                        .foregroundStyle(colorsModel.controlColor)
                        .frame(width: 90, height: 60)
                }
                .disabled(playerManager.currentPracticeSong == nil)
                .background(.thickMaterial, in: Capsule())
                
                Spacer()
                Button {
                    playerManager.jumpForward()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: size, weight: .bold))
                        .foregroundStyle(colorsModel.controlColor)
                        .frame(width: 90, height: 60)
                }
                .background(.thickMaterial, in: Capsule())
                Spacer()
            }.padding(.top, 5)
            HStack {
                Spacer()
                Button {
                    playerManager.restart()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: size, weight: .bold))
                        .foregroundStyle(colorsModel.controlColor)
                        .frame(width: 90, height: 60)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .background(.thickMaterial, in: Capsule())
                Spacer()
            }
            .padding(.top, 8)
         
            VStack(spacing: 3) {
                SystemVolumeSlider(
                    minimumTrackColor: UIColor(colorsModel.controlColor),
                    maximumTrackColor: .systemGray4
                )
                .foregroundStyle(colorsModel.controlColor)
                .frame(maxWidth: .infinity, alignment: .center)
                .frame(height: 40)
                .padding(.vertical, 8)

                Group {
                    if playerManager.currentPracticeSong != nil {
                        EqualizerView()
                    } else {
                        Rectangle().fill(.clear)
                    }
                }
                .frame(height: 40)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, 10)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onChange(of: playerManager.currentPracticeSong?.id) {
            if playerManager.currentPracticeSong != nil {
                playerManager.setSong(
                    playerManager.currentPracticeSong!.song
                )
            }
            else {
                playerManager.currentPracticeSong = nil
                playerManager.pause()
            }
        }
    }
}

// control the system volume
struct SystemVolumeSlider: UIViewRepresentable {

    var minimumTrackColor: UIColor
    var maximumTrackColor: UIColor

    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView()
        view.tintColor = minimumTrackColor

        if let slider = view.subviews.compactMap({ $0 as? UISlider }).first {
            slider.minimumTrackTintColor = minimumTrackColor
            slider.maximumTrackTintColor = maximumTrackColor
            
            slider.minimumValueImage = UIImage(systemName: "speaker.fill")
            slider.maximumValueImage = UIImage(systemName: "speaker.wave.3.fill")
        }

        return view
    }

    func updateUIView(_ view: MPVolumeView, context: Context) {
        if let slider = view.subviews.compactMap({ $0 as? UISlider }).first {
            slider.minimumTrackTintColor = minimumTrackColor
            slider.maximumTrackTintColor = maximumTrackColor
        }
    }
}

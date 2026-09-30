//
//  AetistView.swift
//  Musak
//
//  Created by Ringo Wathelet on 2026/09/21.
//
import SwiftUI
import UIKit


struct ArtistView: View {
    @Environment(PlayerManager.self) var playerManager
    @Environment(ColorsModel.self) var colorsModel
    @Environment(\.networker) private var networker
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack {
                ScrollView {
                    artwork()
                    LyricsView().frame(maxWidth: .infinity, alignment: .leading)
                    Spacer()
                }
            }
        }
        .onAppear {
            
        }
    }
    
    @ViewBuilder
    func artwork() -> some View {
        VStack(spacing: 20) {
            if let lyrics = playerManager.currentSong?.lyrics, let imageData = lyrics.imageData  {
                if let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 300, height: 300)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(.secondary, lineWidth: 1)
                        }
                }
            } else {
                Image(systemName: "music.quarternote.3")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 300, height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(.secondary, lineWidth: 1)
                    }
            }
            Text(playerManager.currentSong?.lyrics.artistName ?? "")
            Text(playerManager.currentSong?.lyrics.releaseDate?.formatted(.dateTime.year().month()) ?? "")
            Text(playerManager.currentSong?.lyrics.trackName ?? "")
            Spacer()
        }
    }
    
}

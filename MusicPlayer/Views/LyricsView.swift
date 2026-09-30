//
//  LyricsView.swift
//  Musak
//
//  Created by Ringo Wathelet on 2026/09/23.
//
import SwiftUI
import UIKit


struct LyricsView: View {
    @Environment(PlayerManager.self) private var playerManager
    @Environment(\.networker) private var networker
    
    @State private var isBusy: Bool = false
    
    var body: some View {
        let lyrics = playerManager.currentSong?.lyrics
        
        VStack {
            if isBusy {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                Spacer()
            } else {
                Text(lyrics?.plainLyrics ?? "no lyrics")
                    .font(.title2)
                    .padding(15)
            }
        } 
    }
}


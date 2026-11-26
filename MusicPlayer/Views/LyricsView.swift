//
//  LyricsView.swift
//  Musak
//
//  Created by Ringo Wathelet on 2026/09/23.
//
import SwiftUI
import UIKit
import LRCLIBKit
import Yams


struct LyricsView: View {
    @Environment(\.networker) private var networker
    @Environment(PlayerManager.self) var playerManager

    let yamlDecoder = YAMLDecoder()
    
    let lyricsClient = LrcClient(
        lrclibID: "uffDOEor4luWEl3ltIARG5BFdaw29uImqIKBTIHVBYY",
        userAgent: "MusicPlayer/1.0"
    )

    @State private var isBusy: Bool = false
    @State private var lyricsRecord: LyricsRecord?
    @State private var lyricsfile: LyricsFile?
    
    var body: some View {
        VStack {
            if isBusy {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                Spacer()
            } else {
                lyricsContent
            }
        }
        .task {
            do {
                isBusy = true
                if let lrc = playerManager.currentPracticeSong?.song.lyrics {
                    let lid = lrc.lyricID ?? Int64.random(in: Int64.min...Int64.max)
                    lyricsRecord = LyricsRecord(id: lid, name: lrc.artistName, trackName: lrc.trackName, artistName: lrc.artistName, albumName: lrc.albumName, duration: lrc.duration, instrumental: lrc.instrumental, hasWordSync: lrc.hasWordSync, plainLyrics: lrc.plainLyrics, syncedLyrics: lrc.syncedLyrics, lyricsfile: lrc.lyricsfile)
                    
                    if let rec = lyricsRecord, let lyricsf = rec.lyricsfile {
                        lyricsfile = try yamlDecoder.decode(LyricsFile.self, from: lyricsf)
                    }
                }
                isBusy = false
            } catch {
                AppLogger.logPublic(error)
                isBusy = false
            }
            
        }
        
    }
    
    @ViewBuilder
    var lyricsContent: some View {
        if lyricsRecord?.hasWordSync == true, let lyricsfile {
            SyncedLyricsView(lyrics: lyricsfile) {
                Int(playerManager.currentTime * 1000)  // <--- in milisec
            }
        } else if let lyrics = lyricsRecord?.plainLyrics {
            Text(lyrics)
                .font(.title2)
                .padding(15)
        }
    }
    
}

struct LyricsSyncView: View {
    let lyrics: LyricsFile
    let currentTimeMs: Int
    
    private var currentLineIndex: Int? {
        lyrics.lines.lastIndex {
            currentTimeMs >= $0.startMs
        }
    }
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(lyrics.lines.enumerated()), id: \.offset) { index, line in
                        LyricLineView(line: line, currentTimeMs: currentTimeMs)
                    }
                }
                .padding()
            }
            .onChange(of: currentLineIndex) { _, index in
                guard let index else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(index, anchor: .center)
                }
            }
        }
    }
}

struct LyricLineView: View {
    @Environment(ColorsModel.self) var colorsModel
    
    let line: LyricLine
    let currentTimeMs: Int
    
    var body: some View {
        Group {
            if let words = line.words, !words.isEmpty {
                wordText(words)
            } else {
                Text(line.text).foregroundStyle(.primary)
            }
        }
        .font(.title3)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func wordText(_ words: [LyricWord]) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                let endMs = word.endMs ?? words.dropFirst(index + 1).first?.startMs
                let isCurrent = currentTimeMs >= word.startMs &&
                (endMs.map { currentTimeMs < $0 } ?? true)
                
//                Text(word.text + " ")
//                    .foregroundStyle(isCurrent ? .purple : .primary)
//                    .bold(isCurrent)
                
                KaraokeWordView(word: word, isActive: isCurrent)
            }
        }
    }
    
}

struct KaraokeWordView3: View {
    let word: LyricWord
    let isActive: Bool

    @State private var bounce = false

    var body: some View {
        VStack(spacing: 5) {
            Circle()
                .fill(isActive ? Color.purple : Color.clear)
                .frame(width: 8, height: 8)
                .offset(y: bounce ? -12 : 0)

            Text(word.text)
                .foregroundStyle(isActive ? Color.purple : Color.primary)
                .fontWeight(isActive ? .semibold : .regular)
        }
        .onChange(of: isActive) { _, active in
            if active {
                bounce = false
                withAnimation(.easeOut(duration: 0.18)) {
                    bounce = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    withAnimation(.easeIn(duration: 0.16)) {
                        bounce = false
                    }
                }
            }
        }
        .onAppear {
            if isActive {
                bounce = true
            }
        }
    }
}

struct KaraokeWordView: View {
    let word: LyricWord
    let isActive: Bool

    @State private var bounce = false

    var body: some View {
        VStack(spacing: 5) {
            Circle()
                .fill(isActive ? Color.purple : Color.clear)
                .frame(width: 8, height: 8)
                .offset(y: bounce ? -10 : 0)
            
            Text(word.text)
                .foregroundStyle(isActive ? Color.purple : Color.primary)
                .fontWeight(isActive ? .semibold : .regular)
        }
        .onChange(of: isActive) { _, active in
            guard active else { return }
            bounce = false
            withAnimation(.interpolatingSpring(stiffness: 200, damping: 12)) {
                bounce = true
            }
        }
        .onAppear {
            if isActive {
                withAnimation(.interpolatingSpring(stiffness: 200, damping: 12)) {
                    bounce = true
                }
            }
        }
    }
}

struct KaraokeWordView1: View {
    let word: LyricWord
    let isActive: Bool
    
    var body: some View {
        VStack(spacing: 5) {
            Circle()
                .fill(isActive ? Color.purple : Color.clear)
                .frame(width: 8, height: 8)
            
            Text(word.text)
                .foregroundStyle(isActive ? Color.purple : Color.primary)
                .fontWeight(isActive ? .semibold : .regular)
        }
        .animation(.easeInOut(duration: 0.12), value: isActive)
    }
}

struct SyncedLyricsView: View {
    let lyrics: LyricsFile
    let playbackTime: () -> Int
    
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.05)) { _ in
            let currentTimeMs = playbackTime()
            LyricsSyncView(lyrics: lyrics, currentTimeMs: currentTimeMs)
        }
    }
}


/*
 
 func tryBetterlyrics(_ artist: Artist) async -> LyricsFile? {
     do {
         if let name = artist.artistName,
            let track = artist.trackName,
            let album = artist.collectionName,
            let duration = artist.trackTimeMillis {
             
             return try await betterLyricsClient.getLyricsFile(
                 trackName: track,
                 artistName: name,
                 albumName: album,
                 duration: UInt(duration / 1000)
             )
         }
     } catch {
         print(error)
     }
     return nil
 }
 
 
//    let betterLyricsClient = LyricsTTMLClient()
 
 
//              print("\n-----> LyricsView before lyricsfile: \(lyricsfile)\n")
 
 // if no words/lines sync from lrclib, try the betterlyrics
//                    if lyricsfile?.lines.count == 0 {
//                        if let betterlyrics = await tryBetterlyrics(artist) {
//                            if betterlyrics.lines.count > 0 {
//                                lyricsfile = betterlyrics
//                                print("\n-----> LyricsView after tryBetterlyrics: \(lyricsfile?.lines.count)\n")
//                            }
//                        }
//                    }

 
 */

/*
 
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
 */

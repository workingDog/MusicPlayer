//
//  ControlView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData
import LRCLIBKit


struct ControlView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ColorsModel.self) var colorsModel
    @Environment(\.networker) private var networker
    @Environment(AppState.self) private var appState
    @Environment(PlayerManager.self) private var playerManager
    
    @AppStorage("lastPracticeSet") private var lastSetId: String = UUID().uuidString
    
    let practiceSet: PracticeSet
    
    @State private var showSongList = false
    @State private var showEditSheet = false
    @State private var autoPlayNext = false
    
    private let playbackRates: [String] = ["1"]
    
    let client = LrcClient()
  
    var body: some View {
        @Bindable var playerManager = playerManager
        
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 1) {
                
                Button {
                    showEditSheet = true
                } label: {
                    Text(practiceSet.title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(10)
                
                ListView("Select a song to play")
                
                Spacer()
                
                HStack {
                    PlayerProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 10)
                    Spacer()
                    Button {
                        playerManager.restart()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 45, weight: .bold))
                            .foregroundStyle(colorsModel.controlColor)
                            .frame(width: 45, height: 45)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                    .background(.thickMaterial, in: Capsule())
                    .padding(.top, 65)
                    .padding(.horizontal, 5)
                }
                
                SongPlayerView()
                    .padding(.top, 33)
                
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .fullScreenCover(isPresented: $showSongList) {
            NavigationStack {
                SongListView(practiceSet: practiceSet)
                    .environment(colorsModel)
                    .environment(\.modelContext, modelContext)
            }
         //   .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .alert("Rename Playlist", isPresented: $showEditSheet) {
            @Bindable var practiceSet = practiceSet
            TextField("Title", text: $practiceSet.title)
            Button("OK") { }
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showSongList = true
                } label: {
                    Image(systemName: "text.badge.plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    ArtistView()
                } label: {
                    Image(systemName: "music.pages")
                        .foregroundStyle(colorsModel.toolsColor)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SoundEqualizerControl()
                    //   EqualizerChart()
                } label: {
                    Image(systemName: "slider.vertical.3")
                        .foregroundStyle(colorsModel.toolsColor)
                }
            }
        }
        .task {
            await findArtistAndLyrics()
        }
        .onChange(of: playerManager.currentPracticeSong?.song.songid) {
            if let song = playerManager.currentPracticeSong {
                playerManager.setSong(song.song)
                if autoPlayNext {
                    autoPlayNext = false
                    playerManager.play()
                }
                Task {
                    await findArtistAndLyrics()
                }
            } else {
                playerManager.pause()
            }
        }
        .onAppear {
            appState.selectedPracticeSet = practiceSet
            playerManager.onSongFinished = playNextSong
            lastSetId = practiceSet.id.uuidString
        }
    }
    
    func playNextSong() {
        guard let current = playerManager.currentPracticeSong,
              let index = practiceSet.orderedSongs.firstIndex(where: {
                  $0.persistentModelID == current.persistentModelID
              })
                else { return }
        let nextIndex = index + 1
        guard nextIndex < practiceSet.orderedSongs.count else { return }
        autoPlayNext = true
        playerManager.currentPracticeSong = practiceSet.orderedSongs[nextIndex]
    }
    
    func moveSongs(from source: IndexSet, to destination: Int) {
        var sorted = practiceSet.orderedSongs
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, song) in sorted.enumerated() {
            song.order = index
        }
    }
    
    @ViewBuilder
    func ListView(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(LocalizedStringKey(title))
                .foregroundStyle(.secondary)
                .padding(10)
            
            List {
                ForEach(practiceSet.orderedSongs) { practice in
                    Button {
                        autoPlayNext = false
                        playerManager.currentPracticeSong = practice
                    } label: {
                        HStack {
                            Image(systemName: "checkmark")
                                .foregroundStyle(colorsModel.tickmarkColor)
                                .opacity(
                                    practice.persistentModelID ==
                                    playerManager.currentPracticeSong?.persistentModelID ? 1 : 0
                                )
                                .font(.title2.bold())
                            VStack {
                                Text(practice.song.lyrics.artistName ?? "")
                                Text(practice.song.title)
                            }
                            .font(.headline.weight(.bold))
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                            .background(colorsModel.itembackColor)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .frame(alignment: .leading)
                    }
                    .listRowInsets(EdgeInsets(top: 2.5,leading: 0,bottom: 2.5,trailing: 0))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 10)
                }
                .onMove(perform: moveSongs)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .environment(\.defaultMinListRowHeight, 40)
        }
    }
    
    func findArtistAndLyrics() async {
        guard let song = playerManager.currentSong else { return }
        if !playerManager.isCurrentSongLoaded {
            playerManager.setSong(song)
        }
        
        // already have the info
        if song.lyrics.lyricID != nil {
            print("----> ControlView already has the lyrics")
            return
        }
        
        // get the basic info first
        var term = song.searchTerm()
        let info = SongSearchInfo(title: song.title, folderName: song.folderName())
        
        // get the artist and the artwork
        var artist: Artist?
        do {
            if let artistName = info.artist {
                term = artistName + " " + info.title
            }
            artist = try await networker.fetchArtist(for: term)
        } catch {
            AppLogger.logPublic(error)
        }
        
        do {
            var lyrics: LyricsRecord
            
            if let artist {
                let durationSec = artist.trackTimeMillis.map { UInt($0 / 1000) }
                lyrics = try await client.getLyrics(
                    trackName: artist.trackName ?? "",
                    artistName: artist.artistName ?? "",
                    albumName: artist.collectionName ?? "",
                    duration: durationSec
                )
                song.lyrics.releaseDate = artist.releaseDate
                song.lyrics.imageData = artist.imageData
            } else {
                lyrics = try await client.lyrics(for: info, duration: song.duration)
                song.lyrics.releaseDate = nil
                song.lyrics.imageData = nil
            }
            
            song.lyrics.lyricID = lyrics.id
            song.lyrics.trackName = lyrics.trackName
            song.lyrics.artistName = lyrics.artistName
            song.lyrics.albumName = lyrics.albumName
            song.lyrics.duration = lyrics.duration
            song.lyrics.instrumental = lyrics.instrumental
            song.lyrics.hasWordSync = lyrics.hasWordSync
            song.lyrics.plainLyrics = lyrics.plainLyrics
            song.lyrics.syncedLyrics = lyrics.syncedLyrics
            song.lyrics.lyricsfile = lyrics.lyricsfile
            
        } catch {
            print("ControlView lookup lyrics:", error)
        }
        
    }
    
}

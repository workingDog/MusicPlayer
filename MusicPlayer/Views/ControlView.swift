//
//  ControlView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData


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
    
    let client = LRCLIBClient()
    
    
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
                
                PlayerProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 15)
                
                SongPlayerView()
                    .padding(.top, 33)
                
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .fullScreenCover(isPresented: $showSongList, onDismiss: checkPlaying) {
            NavigationStack {
                SongListView(practiceSet: practiceSet)
                    .environment(colorsModel)
                    .environment(\.modelContext, modelContext)
            }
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
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(colorsModel.toolsColor)
                }
            }
        }
        .task {
            await findArtistAndLyrics()
        }
        .onChange(of: playerManager.currentPracticeSong?.song.id) {
            if let song = playerManager.currentPracticeSong {
                playerManager.setSong(song.song)
                if autoPlayNext {
                    autoPlayNext = false
                    playerManager.play()
                }
            } else {
                playerManager.pause()
            }
        }
        .onAppear {
            appState.selectedPracticeSet = practiceSet
            if let firstSong = practiceSet.orderedSongs.first {
                playerManager.currentPracticeSong = firstSong
            } else {
                playerManager.currentPracticeSong = nil
            }
            playerManager.state = .stopped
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
        playerManager.currentPracticeSong = practiceSet.orderedSongs[nextIndex]
        autoPlayNext = true
    }
    
    func moveSongs(from source: IndexSet, to destination: Int) {
        var sorted = practiceSet.orderedSongs
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, song) in sorted.enumerated() {
            song.order = index
        }
    }
    
    func reset() {
        playerManager.stop()
        playerManager.currentPracticeSong = nil
        appState.selectedPracticeSong = nil
        appState.isShowingPlayer = false
    }
    
    func checkPlaying() {
        if let song = playerManager.currentPracticeSong?.song,
           !practiceSet.contains(song) {
            reset()
        }
        if playerManager.currentPracticeSong == nil {
            playerManager.currentPracticeSong = practiceSet.orderedSongs.first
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
                            
                            NiceRow(title: practice.song.title)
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
            print("----> ControlView already have the info")
            return
        }
 
        print("----> ControlView getting the lyrics title: \(song.title) folder: \(song.folderName())")
        // get the lyrics first
        do {
            let lyrics = try await client.lyrics(
                for: song.title,
                folderName: song.folderName(),
                duration: song.duration
            )

            song.lyrics.trackName = lyrics.trackName
            song.lyrics.artistName = lyrics.artistName
            song.lyrics.plainLyrics = lyrics.plainLyrics
        } catch {
            print("ControlView LRCLIB lookup lyrics:", error)
        }
        
        print("----> ControlView getting the artwork")
        // get the artwork
        do {
            var term = song.searchTerm()
            if song.lyrics.artistName != nil || song.lyrics.trackName != nil {
                term = song.lyrics.artistName! + " " + song.lyrics.trackName!
            }
            let artist = try await networker.fetchArtist(for: term)
            song.lyrics.releaseDate = artist?.releaseDate
            song.lyrics.imageData = artist?.imageData
        } catch {
            AppLogger.logPublic(error)
        }
    }

}

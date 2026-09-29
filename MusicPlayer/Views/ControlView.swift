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
    
    @Environment(AppState.self) private var appState
    @Environment(PlayerManager.self) private var playerManager
    
    @AppStorage("lastPracticeSet") private var lastSetId: String = UUID().uuidString
    
    let practiceSet: PracticeSet
    
    @State private var showSongList = false
    @State private var showEditSheet = false
    @State private var autoPlayNext = false
    
    private let playbackRates: [PlaybackSpeed] = [.seventy, .eightyFive, .one, .oneFifteen, .oneThirty]
    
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
            ToolbarItem(placement: .automatic) {
#if targetEnvironment(macCatalyst)
                Menu {
                    ForEach(playbackRates) { rate in
                        Button {
                            playerManager.playbackRate = rate
                        } label: {
                            Text(rate.title) +
                            (playerManager.playbackRate == rate
                             ? Text(verbatim: "  ✔︎")
                             : Text(verbatim: ""))
                        }
                    }
                } label: {
                    Image(systemName: "speedometer")
                }
#else
                Menu {
                    ForEach(playbackRates) { rate in
                        Button {
                            playerManager.playbackRate = rate
                        } label: {
                            HStack {
                                Text(rate.title)
                                if playerManager.playbackRate == rate {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "speedometer")
                }
#endif
            }
            
        }
        .background(colorsModel.gradient.ignoresSafeArea())
        .onChange(of: playerManager.currentPracticeSong?.song.id) {
            if let song = playerManager.currentPracticeSong {
                playerManager.setSong(song)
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
        .onDisappear {
            reset()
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
}

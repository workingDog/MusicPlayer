//
//  SongListView.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/29.
//
import SwiftUI
import SwiftData


struct SongListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(ColorsModel.self) private var colorsModel
    @Environment(VoiceSearch.self) var voiceSearch
    
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    
    @State private var selectedSongs: Set<UUID> = []
    @State private var searchText = ""
    @State private var micOn = false
    @State private var showSelectedFirst = true
    @State private var searchType: SearchType = .track
    
    var filteredSongs: [LibrarySong] {
        if searchText.isEmpty {
            return songs
        }
        return songs.filter { song in
            switch searchType {
            case .track:
                song.lyrics.trackName?.localizedCaseInsensitiveContains(searchText) == true
            case .artist:
                song.lyrics.artistName?.localizedCaseInsensitiveContains(searchText) == true
            }
        }
    }
    
    var songsByArtist: [(artist: String, songs: [LibrarySong])] {
        let groups = Dictionary(grouping: filteredSongs) { song in
            song.lyrics.artistName?.isEmpty == false ? song.lyrics.artistName! : "Unknown Artist"
        }
        return groups.map { artist, songs in
            let sortedSongs = songs.sorted {
                ($0.lyrics.trackName ?? $0.title).localizedStandardCompare($1.lyrics.trackName ?? $1.title) == .orderedAscending
            }
            return (artist, sortedSongs)
        }.sorted {
            if showSelectedFirst {
                let lhsSelected = $0.songs.contains { selectedSongs.contains($0.songid) }
                let rhsSelected = $1.songs.contains { selectedSongs.contains($0.songid) }
                if lhsSelected != rhsSelected {
                    return lhsSelected
                }
            }
            return $0.artist.localizedStandardCompare($1.artist) == .orderedAscending
        }
    }
    
    @State private var expandedArtists: Set<String> = []
    
    let practiceSet: PracticeSet
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 12) {
                
                Picker("", selection: $searchType) {
                    Text("Search song").tag(SearchType.track)
                    Text("Search artist").tag(SearchType.artist)
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
                .padding(.horizontal, 15)

                HStack {
                    Text("\(selectedSongs.count) song\(selectedSongs.count == 1 ? "" : "s") selected")
                        .foregroundStyle(.secondary)
                    Image(systemName: selectedSongs.count > 0 ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(colorsModel.tickmarkColor)
                    Spacer()
                }.padding(6)
                
                ScrollViewReader { proxy in
                    List {
                        ForEach(songsByArtist, id: \.artist) { group in
                            DisclosureGroup(
                                isExpanded: Binding(
                                    get: { expandedArtists.contains(group.artist) },
                                    set: { expanded in
                                        if expanded {
                                            expandedArtists.insert(group.artist)
                                        } else {
                                            expandedArtists.remove(group.artist)
                                        }
                                    }
                                )
                            ) {
                                ForEach(group.songs) { song in
                                    Button {
                                        toggle(song)
                                    } label: {
                                        HStack {
                                            Image(systemName:
                                                    selectedSongs.contains(song.songid)
                                                    ? "checkmark.circle.fill"
                                                    : "circle")
                                                .foregroundStyle(colorsModel.tickmarkColor)
                                            
                                            VStack(alignment: .leading) {
                                                Text(song.lyrics.trackName ?? song.title)
                                                    .bold()
                                                    .foregroundStyle(Color.primary)
                                                Text(song.lyrics.artistName ?? "")
                                                    .foregroundStyle(Color.primary)
                                            }
                                            
                                            Spacer()
                                        }
                                    }
                                    .listRowBackground(Color.clear)
                                }
                            } label: {
                                HStack {
                                    Text(group.artist).bold()
                                    Spacer()
                                    if group.songs.contains(where: { selectedSongs.contains($0.songid) }) {
                                        Circle()
                                            .fill(.green)
                                            .frame(width: 12, height: 12)
                                    }
                                    Text("\(group.songs.count)").foregroundStyle(.secondary)
                                }
                            }
                            .listRowBackground(Color.clear)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .searchable(
                        text: $searchText,
                        placement: .automatic,
                        prompt: "Search song..."
                    )
                    .onChange(of: searchText) { oldValue, newValue in
                        if !oldValue.isEmpty, newValue.isEmpty,
                           let firstSong = filteredSongs.first {
                            proxy.scrollTo(firstSong.songid, anchor: .top)
                        }
                    }
                }
            }
            .navigationTitle(practiceSet.title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }.foregroundStyle(Color.primary)
                }
//                ToolbarItem(placement: .automatic) {
//                    Button {
//                        showSelectedFirst.toggle()
//                    } label: {
//                        Image(systemName: "arrow.up.arrow.down")
//                    }
//                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        if micOn {
                            Task {
                                searchText = await voiceSearch.stop()
                                micOn = false
                            }
                        } else {
                            micOn = true
                            voiceSearch.start()
                        }
                    } label: {
                        Image(systemName: micOn ? "microphone.fill" : "microphone")
                    }
                    .tint(micOn ? Color.red : Color.black)
                }
            }
            .onAppear {
                restoreSelection()
            }
        }
    }
    
    func restoreSelection() {
        selectedSongs.removeAll()
        for practiceSong in practiceSet.songs {
            selectedSongs.insert(practiceSong.song.songid)
        }
    }
    
    func toggle(_ song: LibrarySong) {
        if selectedSongs.contains(song.songid) {
            selectedSongs.remove(song.songid)
            practiceSet.removeSong(song, modelContext: modelContext)
        } else {
            selectedSongs.insert(song.songid)
            practiceSet.addSong(song)
        }
    }
    
}

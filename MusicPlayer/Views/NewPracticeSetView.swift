//
//  NewPracticeSetView.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData


struct NewPracticeSetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) var dismiss
    @Environment(ColorsModel.self) var colorsModel
    @Environment(VoiceSearch.self) var voiceSearch
    
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    
    @State private var newSet = PracticeSet(title: "", created: Date(), modified: Date(), songs: [])
    @State private var selectedSongs: Set<UUID> = []
    @State private var searchText = ""
    @State private var micOn = false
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
            return $0.artist.localizedStandardCompare($1.artist) == .orderedAscending
        }
    }
    
    @State private var expandedArtists: Set<String> = []
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack {
                
                NiceTextField(title: "Title (required)", text: $newSet.title).padding(.horizontal, 10)
                
                HStack {
                    Text("\(selectedSongs.count) song\(selectedSongs.count == 1 ? "" : "s") selected")
                        .foregroundStyle(.secondary)
                    Image(systemName: selectedSongs.count > 0 ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(colorsModel.tickmarkColor)
                    Spacer()
                }.padding(6)
                
                Picker("", selection: $searchType) {
                    Text("Search song").tag(SearchType.track)
                    Text("Search artist").tag(SearchType.artist)
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
                .padding(.horizontal, 15)
                
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search song...", text: $searchText)
                        .textFieldStyle(.plain)
                        .padding(10)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.secondary.opacity(0.5), lineWidth: 1)
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(10)
                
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
                                .id(song.songid)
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
            }
            .padding(.top, 20)
        }
        .navigationTitle("Create Playlist")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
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
            reset()
        }
        .onDisappear {
            if !newSet.title.trim().isEmpty {
                savePracticeSet()
            }
        }
    }
    
    private func reset() {
        newSet = PracticeSet(title: "", created: .now, modified: .now, songs: [])
        selectedSongs.removeAll()
        searchText = ""
    }
    
    func toggle(_ song: LibrarySong) {
        if selectedSongs.contains(song.songid) {
            selectedSongs.remove(song.songid)
        } else {
            selectedSongs.insert(song.songid)
        }
    }
    
    func savePracticeSet() {
        newSet.created = .now
        newSet.modified = .now
        for song in songs where selectedSongs.contains(song.songid) {
            newSet.addSong(song)
        }
        modelContext.insert(newSet)
        dismiss()
    }
    
}


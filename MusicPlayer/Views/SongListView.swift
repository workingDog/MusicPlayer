//
//  SongListView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/29.
//
import SwiftUI
import SwiftData


struct SongListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(ColorsModel.self) private var colorsModel
    
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    
    @State private var selectedSongs: Set<UUID> = []
    @State private var searchText = ""
    @State private var showSelectedFirst = false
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
        Dictionary(grouping: filteredSongs) { song in
            song.lyrics.artistName?.isEmpty == false ? song.lyrics.artistName! : "Unknown Artist"
        }
        .map { artist, songs in
            (artist, songs.sorted {
                ($0.lyrics.trackName ?? $0.title).localizedStandardCompare($1.lyrics.trackName ?? $1.title) == .orderedAscending
            })
        }
        .sorted {
            $0.artist.localizedStandardCompare($1.artist) == .orderedAscending
        }
    }
    
    @State private var expandedArtists: Set<String> = []
    
    let practiceSet: PracticeSet
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 20) {
                
                Picker("", selection: $searchType) {
                    Text("Search track").tag(SearchType.track)
                    Text("Search artist").tag(SearchType.artist)
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
                .padding(.horizontal, 15)
                
                Text("\(selectedSongs.count) song\(selectedSongs.count == 1 ? "" : "s") selected")
                    .foregroundStyle(.secondary)
                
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
                                    .id(song.songid)
                                }
                            } label: {
                                HStack {
                                    Text(group.artist)
                                        .bold()
                                    Spacer()
                                    Text("\(group.songs.count)")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .listRowBackground(Color.clear)
                        }
                    }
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
            
            .padding()
            .navigationTitle(practiceSet.title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }.foregroundStyle(Color.primary)
                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        showSelectedFirst.toggle()
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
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



/*
 
 struct SongListView: View {
     @Environment(\.modelContext) private var modelContext
     @Environment(\.dismiss) private var dismiss
     @Environment(ColorsModel.self) private var colorsModel
     
     @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
     
     @State private var selectedSongs: Set<UUID> = []
     @State private var searchText = ""
     @State private var showSelectedFirst = false
     @State private var searchType: SearchType = .track
     
     var filteredSongs: [LibrarySong] {
         let filtered: [LibrarySong]
         if searchText.isEmpty {
             filtered = songs
         } else {
             filtered = songs.filter { song in
                 switch searchType {
                 case .track:
                     song.lyrics.trackName?.localizedCaseInsensitiveContains(searchText) == true
                 case .artist:
                     song.lyrics.artistName?.localizedCaseInsensitiveContains(searchText) == true
                 }
             }
         }
         guard showSelectedFirst else {
             return filtered
         }
         return filtered.sorted { lhs, rhs in
             let lhsSelected = selectedSongs.contains(lhs.songid)
             let rhsSelected = selectedSongs.contains(rhs.songid)

             if lhsSelected != rhsSelected {
                 return lhsSelected
             }
             return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
         }
     }
     
     let practiceSet: PracticeSet
     
     var body: some View {
         ZStack {
             AppBackground().ignoresSafeArea()
             
             VStack(alignment: .leading, spacing: 20) {
                 
                 Picker("", selection: $searchType) {
                     Text("Search track").tag(SearchType.track)
                     Text("Search artist").tag(SearchType.artist)
                 }
                 .pickerStyle(.segmented)
                 .frame(width: 240)
                 .padding(.horizontal, 15)
                 
                 Text("\(selectedSongs.count) song\(selectedSongs.count == 1 ? "" : "s") selected")
                     .foregroundStyle(.secondary)
                 
                 ScrollViewReader { proxy in
                     List {
                         ForEach(filteredSongs) { song in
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
                                         Text(song.lyrics.trackName ?? song.title).bold().foregroundStyle(Color.primary)
                                         Text(song.lyrics.artistName ?? "").foregroundStyle(Color.primary)
                                     }
                                     
                                     Spacer()
                                 }
                             }
                             .listRowBackground(Color.clear)
                             .id(song.songid)
                         }
                     }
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
             
             .padding()
             .navigationTitle(practiceSet.title)
             .toolbar {
                 ToolbarItem(placement: .cancellationAction) {
                     Button("Done") {
                         dismiss()
                     }.foregroundStyle(Color.primary)
                 }
                 ToolbarItem(placement: .automatic) {
                     Button {
                         showSelectedFirst.toggle()
                     } label: {
                         Image(systemName: "arrow.up.arrow.down")
                     }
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

 */

//
//  LibraryView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData
import UniformTypeIdentifiers


enum SearchType: String, CaseIterable {
    case track = "Track"
    case artist = "Artist"
}

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ColorsModel.self) var colorsModel
    @Environment(VoiceSearch.self) var voiceSearch
    
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    @Query(sort: \PracticeSet.title) private var practiceSets: [PracticeSet]
    
    @State private var selectedSongs: Set<UUID> = []
    @State private var searchText = ""
    @State private var searchType: SearchType = .track
    
    @State private var songToDelete: LibrarySong?
    @State private var showDeleteAlert = false
    @State private var showSelectedFirst = false
    @State private var micOn = false
    
    @State private var expandedArtists: Set<String> = []
    
    let supportedAudioTypes = MusicImporter.supportedExtensions
        .compactMap { UTType(filenameExtension: $0) }
    
    var filteredSongs: [LibrarySong] {
        guard !searchText.isEmpty else {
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
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 10) {
                
                Picker("", selection: $searchType) {
                    Text("Search song").tag(SearchType.track)
                    Text("Search artist").tag(SearchType.artist)
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
                .padding(.horizontal, 15)
                
                List {
                    Section(header: Text("Select songs to share")) {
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
                                            Image(systemName: selectedSongs.contains(song.songid)
                                                  ? "checkmark.circle.fill"
                                                  : "circle")
                                            .font(.title2)
                                            .foregroundStyle(selectedSongs.contains(song.songid)
                                                             ? colorsModel.tickmarkColor
                                                             : .secondary)
                                            VStack(alignment: .leading) {
                                                Text(song.lyrics.trackName ?? song.title)
                                                    .bold()
                                                    .foregroundStyle(Color.primary)
                                                Text("Used in \(usageCount(for: song)) Playlists")
                                                    .font(.subheadline)
                                                    .foregroundStyle(Color.primary)
                                            }
                                            Spacer()
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                    }
                                    .listRowBackground(Color.clear)
                                    .swipeActions {
                                        Button(role: .destructive) {
                                            songToDelete = song
                                            showDeleteAlert = true
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(group.artist).bold()
                                    Spacer()
                                    Text("\(group.songs.count)").foregroundStyle(.secondary)
                                }
                            }
                            .listRowBackground(Color.clear)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .searchable(text: $searchText, placement: .automatic, prompt: "Search song...")
            }
        }
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showSelectedFirst.toggle()
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    if micOn {
                        micOn = false
                        Task {
                            searchText = await voiceSearch.stop()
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
            ToolbarItem(placement: .automatic) {
                ShareLinkView().disabled(selectedSongs.isEmpty)
            }
        }
        .alert("Delete Song?", isPresented: $showDeleteAlert, presenting: songToDelete) { song in
            Button("Delete", role: .destructive) {
                delete(song)
            }
            Button("Cancel", role: .cancel) { }
        } message: { song in
            let count = usageCount(for: song)
            if count == 0 {
                Text("\(song.title) permanentdeletion")
            } else if count == 1 {
                Text("\(song.title) usedinplaylist")
            } else {
                Text("\(song.title) is used in \(count) playlists.")
            }
        }
        
    }
    
    @ViewBuilder
    func ShareLinkView() -> some View {
        Group {
            let urls: [URL] = selectedSongsURLs()
            ShareLink(items: urls) {
                Image(systemName: urls.isEmpty
                      ? "square.and.arrow.up"
                      : "square.and.arrow.up.fill")
            }
            .disabled(urls.isEmpty)
            .foregroundStyle(urls.isEmpty ? .secondary: .primary)
        }
    }

    func selectedSongsURLs() -> [URL] {
        songs
            .filter { selectedSongs.contains($0.songid) }
            .map(\.fileURL!)
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }
    
    private func usageCount(for song: LibrarySong) -> Int {
        practiceSets.filter { practiceSet in
            practiceSet.contains(song)
        }.count
    }
    
    func toggle(_ song: LibrarySong) {
        if selectedSongs.contains(song.songid) {
            selectedSongs.remove(song.songid)
        } else {
            selectedSongs.insert(song.songid)
        }
    }
    
    func requestDelete(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        songToDelete = filteredSongs[index]
        showDeleteAlert = true
    }
    
    func delete(_ song: LibrarySong) {
        selectedSongs.remove(song.songid)
        modelContext.delete(song)
    }

}

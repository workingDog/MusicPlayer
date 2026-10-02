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
    
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    @Query(sort: \PracticeSet.title) private var practiceSets: [PracticeSet]
    
    @State private var selectedSongs: Set<UUID> = []
    @State private var searchText = ""
    @State private var searchType: SearchType = .track
    
    @State private var songToDelete: LibrarySong?
    @State private var showDeleteAlert = false
    @State private var showImport = false
    @State private var showSelectedFirst = false
    @State private var isExternalSong = false
    
    let supportedAudioTypes = MusicImporter.supportedExtensions
        .compactMap { UTType(filenameExtension: $0) }
    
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
                
                List {
                    Section(header: Text("Select songs to share")) {
                        ForEach(filteredSongs) { song in
                            Button {
                                toggle(song)
              //                  printSong(song)
                            } label: {
                                HStack {
                                    Image(systemName: selectedSongs.contains(song.songid)
                                          ? "checkmark.circle.fill"
                                          : "circle")
                                    .font(.title2)
                                    .foregroundStyle(selectedSongs.contains(song.songid)
                                                     ? colorsModel.tickmarkColor
                                                     : .secondary
                                    )
                                    VStack(alignment: .leading) {
                                        Text(song.lyrics.trackName ?? song.title).bold().foregroundStyle(Color.primary)
                                        Text(song.lyrics.artistName ?? "").foregroundStyle(Color.primary)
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
                        }
                        .onDelete(perform: requestDelete)
                    }
                }
                .scrollContentBackground(.hidden)
                .searchable(text: $searchText, placement: .automatic, prompt: "Search song...")
            }
        }
        .navigationTitle("Library")
        .toolbar {
//            ToolbarItem(placement: .automatic) {
//                Button {
//                    isExternalSong = false
//                    showImport = true
//                } label: {
//                    Image(systemName: "tray.and.arrow.down")
//                }
//            }
            ToolbarItem(placement: .automatic) {
                Button {
                    showSelectedFirst.toggle()
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
            }
            ToolbarItem(placement: .automatic) {
                ShareLinkView().disabled(selectedSongs.isEmpty)
            }
        }
        .fileImporter(
            isPresented: $showImport,
            allowedContentTypes: supportedAudioTypes,
            allowsMultipleSelection: true
        ) { result in
            do {
                let urls = try result.get()
                if isExternalSong {
  //                  doExternalImport(urls: urls)
                } else {
                    doImport(urls: urls)
                }
            } catch {
                print(error)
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
        songToDelete = songs[index]
        showDeleteAlert = true
    }
    
    func delete(_ song: LibrarySong) {
        selectedSongs.remove(song.songid)
        songToDelete = nil
    }
    
    func doImport(urls: [URL]) {
//        Task {
//            let importer = MusicImporter(modelContext: modelContext)
//            for url in urls {
//                do {
// //                   let _ = try importer.copyToBonOdoriFolder(from: url)
//                } catch {
//                    print("Folder import error:", error)
//                }
//            }
// //           await importer.synchronizeBonOdoriFolder()
//        }
    }
    
    func printSong(_ song: LibrarySong) {
        print("\n---> song.title: \(song.title) ")
        print("---> song.folderName(): \(song.folderName()) ")
        print("---> song.lyrics.trackName: \(song.lyrics.trackName) ")
        print("---> song.lyrics.artistName: \(song.lyrics.artistName) \n")
    }
}

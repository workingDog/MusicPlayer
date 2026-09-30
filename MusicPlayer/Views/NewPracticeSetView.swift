//
//  NewPracticeSetView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData


struct NewPracticeSetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) var dismiss
    @Environment(ColorsModel.self) var colorsModel
    
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    
    @State private var newSet = PracticeSet(title: "", created: Date(), modified: Date(), songs: [])
    @State private var selectedSongs: Set<UUID> = []
    @State private var searchText = ""
    
    var filteredSongs: [LibrarySong] {
        if searchText.isEmpty {
            songs
        } else {
            songs.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) 
            }
        }
    }
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack {
                
                NiceTextField(title: "Title", text: $newSet.title).padding(.horizontal, 10)
                
                Text("\(selectedSongs.count) song\(selectedSongs.count == 1 ? "" : "s") selected")
                    .foregroundStyle(.secondary)
                
                List {
                    Section(header: Text("Songs")) {
                        ForEach(filteredSongs) { song in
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
                                                     : .secondary
                                    )
                                    Text(song.title).font(.title2)
                                    Spacer()
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.clear)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .searchable(text: $searchText, placement: .automatic, prompt: "Search song...")
            }
            .padding(.top, 20)
        }
        .navigationTitle("Create Playlist")
        .navigationBarTitleDisplayMode(.inline)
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


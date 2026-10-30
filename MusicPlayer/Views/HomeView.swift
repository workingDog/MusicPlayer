//
//  HomeView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData


struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ColorsModel.self) var colorsModel
    @Environment(AppState.self) private var appState
    @Environment(PlayerManager.self) private var playerManager
    
    @Query(sort: \PracticeSet.modified) private var practiceSets: [PracticeSet]
    @Query(sort: \LibrarySong.title) private var songs: [LibrarySong]
    @Query private var folders: [MusicFolder]

    @AppStorage("appLanguage") private var appLanguage = AppLanguage.systemDefault
    @AppStorage("lastPracticeSet") private var lastSetId: String = UUID().uuidString
    
    @State private var showHowToUse = false
    @State private var songCount: Int = 0
    @State private var showControl = false
    
    var title: String = "MusicPlayer"
    
    var rootFolders: [MusicFolder] {
        folders
            .filter { $0.parent == nil }
            .sorted { $0.name < $1.name }
    }
    
    
    var body: some View {
        @Bindable var appState = appState
        
        NavigationStack(path: $appState.path) {
            ZStack {
                AppBackground().ignoresSafeArea()
                VStack {
                    
                    Text(title).font(.system(size: 34, design: .serif)).bold()
                        .padding(10)
                    
                    Text("\(practiceSets.count) playlist\(practiceSets.count == 1 ? "" : "s") ")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                    
                    List {
                        ForEach(practiceSets) { practiceSet in
                            NavigationLink(value: practiceSet) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(practiceSet.title)
                                        .font(.headline)
                                        .foregroundStyle(colorsModel.textColor)
                                    
                                    Text("\(practiceSet.songs.count) songs")
                                        .font(.subheadline)
                                        .foregroundStyle(colorsModel.textColor)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(8)
                            .background(appState.selectedPracticeSet == practiceSet
                                        ? colorsModel.itembackColor
                                        : colorsModel.itembackColor.opacity(0.3))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10).stroke(.black, lineWidth: 1)
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 3, bottom: 4, trailing: 3))
                            .listRowSeparator(.hidden)
                        }
                        .onDelete(perform: deletePracticeSets)
                        
                        if practiceSets.isEmpty {
                            ContentUnavailableView("No Playlist",
                                                   systemImage: "music.note.list",
                                                   description: Text("Tap + to create your first Playlist.")
                            )
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 5)
            }
            .onAppear {
                songCount = songs.count
                if let uuidLast = UUID(uuidString: lastSetId),
                   let prac = practiceSets.first(where: {$0.id == uuidLast}) {
                    appState.selectedPracticeSet = prac
                }
                
                // remove duplicates from SwiftData bookmarks
                // removeDuplicates()

                // do this only once
              //  updateTitleAndArtist()
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .navigationDestination(for: PracticeSet.self) { practiceSet in
                ControlView(practiceSet: practiceSet)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showHowToUse.toggle()
                    } label: {
                        Image(systemName: "info.circle")
                            .resizable()
                            .frame(width: 35, height: 35)
                            .foregroundStyle(Color.primary)
                    }
                }
                
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        NewPracticeSetView()
                    } label: {
                        Image(systemName: "plus")
                    }
                    NavigationLink {
                        LibraryView()
                    } label: {
                        Image(systemName: "music.note.list")
                    }
                    NavigationLink {
                        SettingsView(songCount: $songCount)
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
        .sheet(isPresented: $showHowToUse) {
            HowToUseView()
                .environment(colorsModel)
        }
        
    }
    
    func deletePracticeSets(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(practiceSets[index])
        }
    }
    
    func updateTitleAndArtist() {
        var songkount = 0
        for song in songs {
            let info = SongSearchInfo.parse(title: song.title, folderName: song.folderName())
            song.lyrics.trackName = info.title
            song.lyrics.artistName = info.artist
            songkount += 1
            if songkount % 100 == 0 {
                print("---> update songkount: \(songkount)")
            }
        }
        do {
            try modelContext.save()
            print("---> update all done")
        } catch {
            print(error)
        }
    }
    
    func removeDuplicates() {
        do {
            let importer = try MusicImporter(modelContext: modelContext)
            //     importer.printDuplicateSongs()
            importer.removeImportedSongDuplicates()
        } catch {
            print(error)
        }
    }
    
}

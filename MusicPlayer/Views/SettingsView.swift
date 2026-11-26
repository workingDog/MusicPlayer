//
//  SettingsView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI
import SwiftData
import UniformTypeIdentifiers


enum ImportType {
    case folder
    case songs
}

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ColorsModel.self) var colorsModel
    @Environment(PlayerManager.self) private var playerManager
    
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.english.rawValue
    
    @Binding var songCount: Int
    
    @State private var isBusy = false
    @State private var showImport = false
    @State private var importType: ImportType = .folder
    @State private var songsImported: Int = 0
    @State private var folderSongsImported: Int = 0
    
    var body: some View {
        @Bindable var playerManager = playerManager
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Image(systemName: "music.note.list")
                    Text("Total songs: \(songCount)")
                    Spacer()
                }
                .bold()
                .padding(.vertical, 10)
                
                if isBusy {
                    ProgressView()
                }
                
                Text("Language")
                    .font(.title2)
                    .padding(.top, 10)
                
                Picker("", selection: $appLanguage) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName)
                            .tag(lang.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 250)
                .padding(15)
                
                HStack {
                    Text("Sleep timer ").font(.title2)
                    SleepTimerMenu(playerManager: playerManager)
                    Spacer()
                }
                .frame(width: 380)
                .padding(.vertical, 20)

                Text("Colors").font(.title2).padding(.bottom, 10)
                ColorSettingsView()
                
                Spacer()
            }
            .padding(15)
            .padding(.top, 20)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    importType = .folder
                    showImport = true
                } label: {
                    Image(systemName: "tray.and.arrow.down")
                }
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    importType = .songs
                    showImport = true
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
            }
            ToolbarItem(placement: .automatic) {
                NavigationLink {
                    LibraryView()
                } label: {
                    Image(systemName: "music.note.list")
                }
            }
        }
        .fileImporter(
            isPresented: $showImport,
            allowedContentTypes: importType == .songs ? [.audio] : [.folder],
            allowsMultipleSelection: importType == .songs
        ) { result in
            do {
                let urls = try result.get()
                switch importType {
                    case .folder: doImportFolders(urls: urls)
                    case .songs: doImportSongs(urls: urls)
                }
            } catch {
                print(error)
            }
        }
        .onDisappear {
            colorsModel.storeSettings()
        }
    }

    func doImportFolders(urls: [URL]) {
        isBusy = true
        
        Task {
            do {
                let importer = try MusicImporter(modelContext: modelContext)
                
                if let rootURL = urls.first {
                    let importedFolders = try await importer.importFolderContents(at: rootURL)
                    let importedCount = importedFolders.reduce(0) {
                        $0 + $1.totalSongCount
                    }
                    
                    try modelContext.save()
                    
                    folderSongsImported = importedCount
                    songCount += importedCount
                }
            } catch {
                print("doImportFolders error:", error)
            }
            
            isBusy = false
        }
    }

    func doImportSongs(urls: [URL]) {
        isBusy = true
        Task {
            do {
                let importer = try MusicImporter(modelContext: modelContext)
                for url in urls {
                    let _ = try await importer.importSong(from: url)
                }
            } catch {
                print("doImportSongs error:", error)
            }
            isBusy = false
        }
    }

}

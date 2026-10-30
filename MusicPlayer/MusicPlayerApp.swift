//
//  MusicPlayerApp.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/09/30.
//
import SwiftUI
import SwiftData


@main
struct MusicPlayerApp: App {
    
    @State private var colorsModel = ColorsModel()
    @State private var appState = AppState()
    @State private var playerManager = PlayerManager()
    @State private var voiceSearch = VoiceSearch()
    
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.systemDefault
    
    let networker = Networker()
    
    var sharedModelContainer: ModelContainer = {
        let appSupportDir = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!
        
        do {
            try FileManager.default.createDirectory(
                at: appSupportDir,
                withIntermediateDirectories: true
            )
        } catch {
            print("Couldn't create Application Support:", error)
            fatalError("Couldn't create Application Support directory: \(error)")
        }
        let storeURL = appSupportDir.appending(path: "MusicPlayer.sqlite")
        print("\n---> database at: \(storeURL.absoluteString)\n")
        let schema = Schema([LibrarySong.self, PracticeSet.self, PracticeSong.self, MusicFolder.self, LyricsModel.self])
        let config = ModelConfiguration(schema: schema, url: storeURL)
        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            print("Could not create ModelContainer:", error)
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
    
    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(colorsModel)
                .environment(appState)
                .environment(playerManager)
                .environment(voiceSearch)
                .environment(\.networker, networker)
                .environment(\.locale, Locale(identifier: appLanguage))
                .preferredColorScheme(.light)
                .onAppear {
                    #if targetEnvironment(macCatalyst)
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                        windowScene.titlebar?.titleVisibility = .hidden
                    }
                    #endif
                }
        }
        .modelContainer(sharedModelContainer)
    }
    
}

/*
 
 /Users/ringo/Library/Containers/com.ringow.MusicPlayer/Data/Library/
 
 /Users/ringo/Library/Containers/com.ringow.MusicPlayer/Data/Library/Application%20Support/MusicPlayer.sqlite
 
 */

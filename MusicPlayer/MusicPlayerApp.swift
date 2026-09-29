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
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var colorsModel = ColorsModel()
    @State private var appState = AppState()
    @State private var playerManager = PlayerManager()
    
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.systemDefault
    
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
        let schema = Schema([LibrarySong.self, PracticeSet.self, PracticeSong.self])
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
                .environment(\.locale, Locale(identifier: appLanguage))
                .onOpenURL { url in
                    Task {
                        do {
                            let importer = MusicImporter(modelContext: sharedModelContainer.mainContext)
                            let _ = try importer.copyToBonOdoriFolder(from: url)
                            await importer.synchronizeBonOdoriFolder()
                        } catch {
                            print(error)
                        }
                    }
                }
                .preferredColorScheme(.light)
        }
        .modelContainer(sharedModelContainer)
    }
    
}


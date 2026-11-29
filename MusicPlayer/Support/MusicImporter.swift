//
//  MusicImporter.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/29.
//
import Foundation
import SwiftUI
import SwiftData
import UniformTypeIdentifiers


final class MusicImporter {
    let modelContext: ModelContext

    private var importedSongCount = 0
    
    static let supportedExtensions: Set<String> = [
        "mp3", "m4a", "aac", "wav", "aiff", "caf", "flac"
    ]
    
    static let manifestFile = "music-manifest.json"
    
    init(modelContext: ModelContext) throws {
        self.modelContext = modelContext
    }
    
    func importSong(from sourceURL: URL) async throws -> Bool {
        let accessing = sourceURL.startAccessingSecurityScopedResource()
        print("---> Security access granted: \(accessing)")
        defer {
            if accessing {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let bookmark = try sourceURL.bookmarkData()

        let title = sourceURL.deletingPathExtension().lastPathComponent
        let importedFolder = generalFolder()

        let song = LibrarySong(
            title: title,
            duration: 0,
            filename: sourceURL.path,
            bookmark: bookmark,
            folder: importedFolder,
            lyrics: LyricsModel(),
            isFavorite: true
        )

        // update trackName and artistName
        let info = SongSearchInfo.parse(title: title, folderName: song.folderName())
        song.lyrics.trackName = info.title
        song.lyrics.artistName = info.artist
        
        print("---> song.lyrics.trackName: \(song.lyrics.trackName)")
        print("---> song.lyrics.artistName: \(song.lyrics.artistName)")

        modelContext.insert(song)

        try modelContext.save()
        
        return true
    }
    
    func readTheFile(_ fileUrl: URL) -> Data? {
        do {
            guard FileManager.default.fileExists(atPath: fileUrl.path) else {
                print("file does not exist at: \(fileUrl.path)")
                return nil
            }
            
            return try Data(contentsOf: fileUrl)
        } catch {
            print(error)
            return nil
        }
    }
    
    func importFolder(at url: URL, parent: MusicFolder?) async throws -> MusicFolder? {
        let folder = MusicFolder(path: url.path, name: url.lastPathComponent)
        folder.parent = parent
        
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        let contents = try FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        
        var importedSubfolders: [MusicFolder] = []
        
        for childURL in contents {
            do {
                let values = try childURL.resourceValues(forKeys: [.isDirectoryKey])
                guard values.isDirectory == true else {
                    continue
                }
                if let subfolder = try await importFolder(at: childURL, parent: folder) {
                    importedSubfolders.append(subfolder)
                }
            } catch {
                print("---> FOLDER IMPORT FAILED: \(childURL.path)")
                print("---> ERROR: \(error)")
            }
        }
        
        var importedSongs: [LibrarySong] = []
        
        for fileURL in contents {
            do {
                let values = try fileURL.resourceValues(forKeys: [.isDirectoryKey])
                guard values.isDirectory != true else {
                    continue
                }
                let ext = fileURL.pathExtension.lowercased()
                guard Self.supportedExtensions.contains(ext) else {
                    continue
                }

                let bookmark = try fileURL.bookmarkData()

                let song = LibrarySong(
                    title: fileURL.deletingPathExtension().lastPathComponent,
                    duration: 0,
                    filename: fileURL.path,
                    bookmark: bookmark,
                    folder: folder,
                    lyrics: LyricsModel(),
                    isFavorite: false
                )
                
                importedSongs.append(song)
                importedSongCount += 1
                
                if importedSongCount % 100 == 0 {
                    print("---> importedSongCount: \(importedSongCount)")
                }
                
            } catch {
                print("---> IMPORT FAILED: \(fileURL.path)")
                print("---> ERROR: \(error)")
            }
        }
        
        guard !importedSongs.isEmpty || !importedSubfolders.isEmpty else {
            return nil
        }

        for song in importedSongs {
            song.folder = folder
            
            // update trackName and artistName
            let info = SongSearchInfo.parse(title: song.title, folderName: song.folderName())
            song.lyrics.trackName = info.title
            song.lyrics.artistName = info.artist
            
//            print("---> song.lyrics.trackName: \(song.lyrics.trackName)")
//            print("---> song.lyrics.artistName: \(song.lyrics.artistName)")
            
            modelContext.insert(song)
        }
        
        modelContext.insert(folder)
        
        return folder
    }
    
    func generalFolder() -> MusicFolder {
        let importedPath = "__IMPORTED_SONGS__"
        
        do {
            let descriptor = FetchDescriptor<MusicFolder>(
                predicate: #Predicate {  $0.path == importedPath }
            )
            
            if let existing = try modelContext.fetch(descriptor).first {
                return existing
            }
            
            let folder = MusicFolder(path: importedPath, name: "Imported Songs")
            
            modelContext.insert(folder)
            return folder
        } catch {
            print(error)
            
            return MusicFolder(
                path: importedPath,
                name: "Imported Songs"
            )
        }
    }
    
    func importFolderContents(at url: URL) async throws -> [MusicFolder] {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let contents = try FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        
        var importedFolders: [MusicFolder] = []
        
        for childURL in contents {
            let values = try childURL.resourceValues(forKeys: [.isDirectoryKey])
            guard values.isDirectory == true else {
                continue
            }
            if let folder = try await importFolder(at: childURL, parent: nil) {
                importedFolders.append(folder)
            }
        }
        
        return importedFolders
    }

    
    
    /*
    func removeDuplicateSongs() {
        do {
            let songs = try modelContext.fetch(FetchDescriptor<LibrarySong>())

            var seenPaths = Set<String>()
            var duplicates = [LibrarySong]()

            for song in songs {
                var isStale = false
                let url = try URL(
                    resolvingBookmarkData: song.bookmark,
                    options: [], //[.withSecurityScope],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )

                let path = url.standardizedFileURL.path

                if seenPaths.contains(path) {
                    duplicates.append(song)
                } else {
                    seenPaths.insert(path)
                }
            }

            for song in duplicates {
                modelContext.delete(song)
            }

            try modelContext.save()

            print("Removed \(duplicates.count) duplicate songs")
        } catch {
            print("Failed to remove duplicate songs:", error)
        }
    }
    */
    
    func removeImportedSongDuplicates() {
        do {
            let songs = try modelContext.fetch(FetchDescriptor<LibrarySong>())

            var songsByPath: [String: [LibrarySong]] = [:]

            for song in songs {
                do {
                    var isStale = false
                    let url = try URL(
                        resolvingBookmarkData: song.bookmark,
                        options: [],
                        relativeTo: nil,
                        bookmarkDataIsStale: &isStale
                    )
                    let path = url.standardizedFileURL.path
                    songsByPath[path, default: []].append(song)
                } catch {
                    print("❌ Cannot resolve bookmark:", song.title, error)
                }
            }

            var deletedCount = 0

            for songs in songsByPath.values where songs.count > 1 {
                
                // just these songs in the folder "Imported Songs"
                for song in songs where song.folder?.name == "Imported Songs" {
                    print("Deleting:", song.title, song.songid)
                    modelContext.delete(song)
                    deletedCount += 1
                }
                
                // general case
//                for song in songs {
//                    print("Deleting:", song.title, song.songid)
//                    modelContext.delete(song)
//                    deletedCount += 1
//                }
            }

            try modelContext.save()

            print("Deleted \(deletedCount) duplicate songs.")

        } catch {
            print("❌ Failed to remove duplicates:", error)
        }
    }
    
    func printDuplicateSongs() {
        do {
            let songs = try modelContext.fetch(
                FetchDescriptor<LibrarySong>(sortBy: [SortDescriptor(\.title)])
            )

            var songsByPath: [String: [LibrarySong]] = [:]

            for song in songs {
                do {
                    var isStale = false

                    let url = try URL(
                        resolvingBookmarkData: song.bookmark,
                        options: [], // [.withSecurityScope],
                        relativeTo: nil,
                        bookmarkDataIsStale: &isStale
                    )

                    let path = url.standardizedFileURL.path
                    songsByPath[path, default: []].append(song)

                    if isStale {
                        print("⚠️ Stale bookmark: \(song.title)")
                        print("   \(path)")
                    }
                } catch {
                    print("❌ Cannot resolve bookmark: \(song.title)")
                    print("   \(error)")
                }
            }

            let duplicateGroups = songsByPath.filter { $0.value.count > 1 }

            print("")
            print("========================================")
            print("Duplicate bookmark report")
            print("========================================")
            print("Total songs: \(songs.count)")
            print("Duplicate groups: \(duplicateGroups.count)")
            print("Duplicate records: \(duplicateGroups.values.reduce(0) { $0 + $1.count - 1 })")
            print("========================================")
            
//            for (path, songs) in duplicateGroups.sorted(by: { $0.key < $1.key }) {
//                print("")
//                print("DUPLICATE:")
//                print(path)
//
//                for (index, song) in songs.enumerated() {
//                    print("  \(index + 1). \(song.title)")
//                    print("     songid: \(song.songid)")
//                    print("     folder: \(song.folder?.name ?? "No folder")")
//                }
//            }
            
            for (path, songs) in songsByPath where songs.count > 1 {
                let importedSongs = songs.filter {$0.folder?.name == "Imported Songs"}
                for song in importedSongs {
                    print("WOULD DELETE:")
                    print("  \(song.title)")
                    print("  songid: \(song.songid)")
                    print("  folder: \(song.folder?.name ?? "No folder")")
                    print("  path: \(path)")
                    print("")
                }
            }
        
            print("")
            print("========================================")
            print("End duplicate report")
            print("========================================")

        } catch {
            print("❌ Failed to fetch songs:", error)
        }
    }
}

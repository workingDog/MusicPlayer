//
//  MusicImporter.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/29.
//
import Foundation
import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import AVKit
import AVFoundation
import MediaPlayer
import CryptoKit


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
        defer {
            if accessing {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

#if os(macOS)
        let bookmark = try sourceURL.bookmarkData(
            options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
#else
        let bookmark = try sourceURL.bookmarkData()
#endif
        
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
                
#if os(macOS)
                let bookmark = try fileURL.bookmarkData(
                    options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
#else
                let bookmark = try fileURL.bookmarkData()
#endif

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
    
}

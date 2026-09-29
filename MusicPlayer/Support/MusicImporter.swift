//
//  MusicImporter.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/29.
//
import Foundation
import SwiftData
import CryptoKit
import UIKit
import SwiftUI


struct MusicImporter {
    let modelContext: ModelContext
    
    static let supportedExtensions: Set<String> = [
        "mp3", "m4a", "aac", "wav", "aiff", "caf", "flac"
    ]
    static let demoSongs = ["日本橋音頭の例", "東京音頭の例"]
    
    func copyToBonOdoriFolder(from sourceURL: URL) throws -> URL {
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }
        
        let fileManager = FileManager.default
        
        guard let documents = fileManager.urls(for: .documentDirectory,in: .userDomainMask).first else {
            throw CocoaError(.fileNoSuchFile)
        }
        
        var destinationURL = documents.appendingPathComponent(sourceURL.lastPathComponent)
        
        if fileManager.fileExists(atPath: destinationURL.path) {
            let base = sourceURL.deletingPathExtension().lastPathComponent
            let ext = sourceURL.pathExtension
            var number = 2
            
            repeat {
                destinationURL = documents.appendingPathComponent("\(base) \(number).\(ext)")
                number += 1
            } while fileManager.fileExists(atPath: destinationURL.path)
        }
        
        try fileManager.copyItem(at: sourceURL, to: destinationURL)
        
        return destinationURL
    }
    
    func synchronizeBonOdoriFolder() async {
        let descriptor = FetchDescriptor<LibrarySong>(sortBy: [SortDescriptor(\.title)])
        let songs = (try? modelContext.fetch(descriptor)) ?? []
        
        let fileManager = FileManager.default
        guard let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        
        do {
            let urls = try fileManager.contentsOfDirectory(
                at: documents,
                includingPropertiesForKeys: [.isDirectoryKey]
            )
            
            let audioFiles = try urls.filter { url in
                let values = try url.resourceValues(forKeys: [.isDirectoryKey])
                return values.isDirectory != true &&
                Self.supportedExtensions.contains(url.pathExtension.lowercased())
            }
            
            let existingByFilename = Dictionary(
                uniqueKeysWithValues: songs.map { ($0.filename, $0) }
            )
            
            var filenamesSeen = Set<String>()
            
            for url in audioFiles {
                let filename = url.lastPathComponent
                filenamesSeen.insert(filename)
                
                if let song = existingByFilename[filename] {
                    let hash = try Utility.sha256(of: url)
                    if song.sha256 != hash {
                        song.sha256 = hash
                    }
                } else {
                    let hash = try Utility.sha256(of: url)
                    let duration = try await url.audioDuration()
                    let song = LibrarySong(
                        title: url.deletingPathExtension().lastPathComponent,
                        duration: duration,
                        sha256: hash,
                        filename: filename,
                        bookmarkData: nil,
                        isExternal: false
                    )
                    modelContext.insert(song)
                }
            }
            
            for song in songs where !song.isExternal {
                if !filenamesSeen.contains(song.filename) {
                    modelContext.delete(song)
                }
            }
            
            if modelContext.hasChanges {
                try modelContext.save()
            }
            
        } catch {
            print("BonOdori synchronization error:", error)
        }
    }
    
    func storeDemoSongs() throws {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        
        for name in MusicImporter.demoSongs {
            guard let sourceURL = Bundle.main.url(forResource: name, withExtension: "mp3") else {
                print("Missing bundled file \(name).mp3")
                continue
            }
            let destinationURL = documents.appendingPathComponent("\(name).mp3")
            // Don't overwrite if the user already has the file.
            guard !FileManager.default.fileExists(atPath: destinationURL.path) else {
                continue
            }
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        }
    }
    
    func readTheFile(_ fileUrl: URL) -> Data? {
        do {
            guard FileManager.default.fileExists(atPath: fileUrl.path) else {
                print("file does not exist at: \(fileUrl.path)")
                return nil
            }
            let data = try Data(contentsOf: fileUrl)
            return data
        } catch {
            print(error)
        }
        return nil
    }
    
    func delete(_ song: LibrarySong) {
        do {
            let descriptor = FetchDescriptor<PracticeSet>()
            let practiceSets = try modelContext.fetch(descriptor)
            for practiceSet in practiceSets {
                practiceSet.removeSong(song, modelContext: modelContext)
            }
            // do not delete the audio file for external songs
            if !song.isExternal {
                // Delete the actual audio file first.
                try song.deleteFile()
            }
            // Then remove the metadata.
            modelContext.delete(song)
            try modelContext.save()
        } catch {
            print(error)
        }
    }
    
    // not in use
    func importExternalFile(from url: URL) async throws {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        let bookmarkData = try url.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        
        let hash = try Utility.sha256(of: url)
        let duration = try await url.audioDuration()
        
        let title = url.deletingPathExtension().lastPathComponent
        
        let song = LibrarySong(
            title: title,
            duration: duration,
            sha256: hash,
            filename: url.lastPathComponent,
            bookmarkData: bookmarkData,
            isExternal: true
        )
        
        modelContext.insert(song)
        try modelContext.save()
    }
    
}

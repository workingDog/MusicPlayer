//
//  Models.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//

import Foundation
import SwiftData


@Model
final class LibrarySong: Identifiable {
    
    @Attribute(.unique) var id = UUID()
    
    var title: String
    var duration: Double
    var sha256: String
    var filename: String
    var bookmarkData: Data?
    var isExternal: Bool = false   // false for files in BonOdori folder, true for external files

    init(
        title: String,
        duration: Double,
        sha256: String,
        filename: String,
        bookmarkData: Data? = nil,
        isExternal: Bool = false
    ) {
        self.title = title
        self.duration = duration
        self.sha256 = sha256
        self.filename = filename
        self.bookmarkData = bookmarkData
        self.isExternal = isExternal
    }
    
    var externalURL: URL? {
        guard isExternal, let bookmarkData else { return nil }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            return url
        } catch {
            print("Could not resolve bookmark:", error)
            return nil
        }
    }
 
}

extension LibrarySong {

    var fileURL: URL {
        FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask).first!
            .appendingPathComponent(filename)
    }
    
    func withFileURL<T>(_ body: (URL) throws -> T) throws -> T {
        let url: URL
        if isExternal {
            guard let externalURL else {
                throw NSError(
                    domain: "LibrarySong",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Could not resolve external file."]
                )
            }
            url = externalURL
        } else {
            url = fileURL
        }
        return try body(url)
    }

    func deleteFile() throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: fileURL.path) {
            try fm.removeItem(at: fileURL)
        }
    }
    
}

@Model
final class PracticeSet: Identifiable {
    
    @Attribute(.unique) var id = UUID()
    
    var title: String
    var created = Date()
    var modified = Date()
    
    @Relationship(deleteRule: .cascade) var songs: [PracticeSong] = []
    
    init(id: UUID = UUID(), title: String, created: Date = Date(), modified: Date = Date(), songs: [PracticeSong]) {
        self.id = id
        self.title = title
        self.created = created
        self.modified = modified
        self.songs = songs
    }
    
}

extension PracticeSet {
    
    var orderedSongs: [PracticeSong] {
        songs.sorted { $0.order < $1.order }
    }
    
    func contains(_ song: LibrarySong) -> Bool {
        songs.contains { $0.song.id == song.id }
    }
    
    func addSong(_ song: LibrarySong) {
        guard !contains(song) else { return }
        
        let practiceSong = PracticeSong(song: song, order: songs.count)
        
        songs.append(practiceSong)
        modified = .now
    }
    
    func removeSong(_ song: LibrarySong, modelContext: ModelContext) {
        let removed = songs.filter { $0.song.id == song.id }
        songs.removeAll { $0.song.id == song.id }
        for practiceSong in removed {
            modelContext.delete(practiceSong)
        }
        for (index, practiceSong) in songs.enumerated() {
            practiceSong.order = index
        }
        modified = .now
    }

}

@Model
final class PracticeSong: Identifiable {
    var order: Int
    var completed = false
    
    @Relationship var song: LibrarySong
    
    init(song: LibrarySong, order: Int) {
        self.song = song
        self.order = order
    }
}

//
//  Models.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//

import Foundation
import SwiftData


@Model
final class LyricsModel {
    @Attribute(.unique) var modelId = UUID()

    var lyricID: Int?
    
    var trackName: String?
    var artistName: String?
    var albumName: String?
    var duration: Double?
    var instrumental: Bool?
    var plainLyrics: String?
    
    var releaseDate: Date?
    var imageData: Data?  // image of the artist cover
    
    init() { }
    
    init(lyricID: Int? = nil, trackName: String? = nil, artistName: String? = nil, albumName: String? = nil, duration: Double? = nil, instrumental: Bool? = nil, plainLyrics: String? = nil, releaseDate: Date? = nil, imageData: Data? = nil) {

        self.lyricID = lyricID
        self.trackName = trackName
        self.artistName = artistName
        self.albumName = albumName
        self.duration = duration
        self.instrumental = instrumental
        self.plainLyrics = plainLyrics
        self.releaseDate = releaseDate
        self.imageData = imageData
    }
    
    init(_ lyrics: Lyrics) {
        self.lyricID = lyrics.id
        self.trackName = lyrics.trackName
        self.artistName = lyrics.artistName
        self.albumName = lyrics.albumName
        self.duration = lyrics.duration
        self.instrumental = lyrics.instrumental
        self.plainLyrics = lyrics.plainLyrics
        self.releaseDate = nil
        self.imageData = nil
    }

}

@Model
final class LibrarySong {

    @Attribute(.unique) var songid = UUID()
    
    var title: String
    var duration: Double
    var filename: String
    var bookmark: Data
    var isFavorite: Bool = false
    
    @Relationship(deleteRule: .cascade) var lyrics: LyricsModel

    @Relationship var folder: MusicFolder?

    var fileURL: URL? {
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmark,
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
    
    init(
        title: String,
        duration: Double,
        filename: String,
        bookmark: Data,
        folder: MusicFolder,
        lyrics: LyricsModel = LyricsModel(),
        isFavorite: Bool = false
    ) {
        self.title = title
        self.duration = duration
        self.filename = filename
        self.bookmark = bookmark
        self.folder = folder
        self.lyrics = lyrics
        self.isFavorite = isFavorite
    }

}

extension LibrarySong {

    func withFileURL<T>(_ body: (URL) throws -> T) throws -> T {
        var stale = false
        let url = try URL(
            resolvingBookmarkData: bookmark,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        )
        guard url.startAccessingSecurityScopedResource() else {
            throw CocoaError(.fileReadNoPermission)
        }
        defer {
            url.stopAccessingSecurityScopedResource()
        }
        return try body(url)
    }
    
    func searchTerm() -> String {
        var searchTerm = title
        if let url = URL(string: filename) {
            let folderName = url.deletingLastPathComponent().lastPathComponent
            searchTerm = folderName + " " + title
        }
        return searchTerm
    }
    
    func folderName() -> String {
        if let url = URL(string: filename) {
            return url.deletingLastPathComponent().lastPathComponent
        }
        return ""
    }
     
}

@Model
final class MusicFolder {

    @Attribute(.unique) var path: String

    var name: String

    @Relationship(deleteRule: .cascade) var songs: [LibrarySong] = []

    @Relationship(inverse: \MusicFolder.parent) var children: [MusicFolder] = []

    var parent: MusicFolder?

    init(path: String, name: String) {
        self.path = path
        self.name = name
    }
}

extension MusicFolder {

    var outlineChildren: [MusicFolder]? {
        children.isEmpty ? nil : children
    }
    
    var totalSongCount: Int {
        songs.count + children.reduce(0) { $0 + $1.totalSongCount }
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
        songs.contains { $0.song.songid == song.songid }
    }
    
    func addSong(_ song: LibrarySong) {
        guard !contains(song) else { return }
        
        let practiceSong = PracticeSong(song: song, order: songs.count)
        
        songs.append(practiceSong)
        modified = .now
    }
    
    func removeSong(_ song: LibrarySong, modelContext: ModelContext) {
        let removed = songs.filter { $0.song.songid == song.songid }
        songs.removeAll { $0.song.songid == song.songid }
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








/*
 
 
 // This file was generated from JSON Schema using quicktype, do not modify it directly.
 // To parse the JSON, add this file to your project and do:
 //
 //   let welcome = try? JSONDecoder().decode(Welcome.self, from: jsonData)

 import Foundation

 // MARK: - LyricData
 struct LyricData: Codable {
     let alignedWords: [AlignedWord]
     let waveformData: [Double]
     let hootCer: Double
     let isStreamed: Bool
     let alignedLyrics: [AlignedLyric]

     enum CodingKeys: String, CodingKey {
         case alignedWords = "aligned_words"
         case waveformData = "waveform_data"
         case hootCer = "hoot_cer"
         case isStreamed = "is_streamed"
         case alignedLyrics = "aligned_lyrics"
     }
 }

 // MARK: - AlignedLyric
 struct AlignedLyric: Codable {
     let text: String
     let startS: Double
     let endS: Double
     let section: String
     let words: [Word]

     enum CodingKeys: String, CodingKey {
         case text = "text"
         case startS = "start_s"
         case endS = "end_s"
         case section = "section"
         case words = "words"
     }
 }

 // MARK: - Word
 struct Word: Codable {
     let text: String
     let startS: Double
     let endS: Double

     enum CodingKeys: String, CodingKey {
         case text = "text"
         case startS = "start_s"
         case endS = "end_s"
     }
 }

 // MARK: - AlignedWord
 struct AlignedWord: Codable {
     let word: String
     let success: Bool
     let startS: Double
     let endS: Double
     let pAlign: Double

     enum CodingKeys: String, CodingKey {
         case word = "word"
         case success = "success"
         case startS = "start_s"
         case endS = "end_s"
         case pAlign = "p_align"
     }
 }

 
 
 */

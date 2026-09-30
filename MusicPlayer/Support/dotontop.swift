//
//  dotontop.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/09/30.
//
/*
 
 https://github.com/jpsim/Yams
 
 struct LyricsFile: Decodable {
     let version: String
     let metadata: LyricsMetadata
     let lines: [LyricsLine]?
     let plain: String?
 }

 struct LyricsMetadata: Decodable {
     let title: String
     let artist: String
     let durationMs: Int?

     enum CodingKeys: String, CodingKey {
         case title
         case artist
         case durationMs = "duration_ms"
     }
 }

 struct LyricsLine: Decodable, Identifiable {
     let id = UUID()
     let text: String
     let startMs: Int
     let endMs: Int?
     let words: [LyricsWord]?

     enum CodingKeys: String, CodingKey {
         case text
         case startMs = "start_ms"
         case endMs = "end_ms"
         case words
     }
 }

 struct LyricsWord: Decodable, Identifiable {
     let id = UUID()
     let text: String
     let startMs: Int
     let endMs: Int?

     enum CodingKeys: String, CodingKey {
         case text
         case startMs = "start_ms"
         case endMs = "end_ms"
     }
 }

 
 https://lrclib.net/api/get?artist_name=...&track_name=...&duration=...

 
 struct LRCLIBResponse: Decodable {
     let id: Int?
     let trackName: String?
     let artistName: String?
     let plainLyrics: String?
     let syncedLyrics: String?
     let lyricsfile: String?

     enum CodingKeys: String, CodingKey {
         case id
         case trackName
         case artistName
         case plainLyrics
         case syncedLyrics
         case lyricsfile
     }
 }

 enum LyricsError: Error {
     case invalidResponse
     case noLyrics
     case noWordSyncedLyrics
 }

 func fetchLyrics(
     artist: String,
     title: String,
     duration: TimeInterval? = nil
 ) async throws -> LyricsFile {
     
     var components = URLComponents(string: "https://lrclib.net/api/get")!
     
     var queryItems = [
         URLQueryItem(name: "artist_name", value: artist),
         URLQueryItem(name: "track_name", value: title)
     ]
     
     if let duration {
         queryItems.append(
             URLQueryItem(
                 name: "duration",
                 value: String(Int(duration.rounded()))
             )
         )
     }
     
     components.queryItems = queryItems
     
     var request = URLRequest(url: components.url!)
     request.setValue(
         "MyMusicApp/1.0",
         forHTTPHeaderField: "User-Agent"
     )
     
     let (data, response) = try await URLSession.shared.data(for: request)
     
     guard
         let httpResponse = response as? HTTPURLResponse,
         200..<300 ~= httpResponse.statusCode
     else {
         throw LyricsError.invalidResponse
     }
     
     let result = try JSONDecoder().decode(LRCLIBResponse.self, from: data)
     
     guard let yaml = result.lyricsfile else {
         throw LyricsError.noWordSyncedLyrics
     }
     
     let lyricsFile = try YAMLDecoder().decode(
         LyricsFile.self,
         from: yaml
     )
     
     guard
         let lines = lyricsFile.lines,
         lines.contains(where: { !$0.words.orEmpty.isEmpty })
     else {
         throw LyricsError.noWordSyncedLyrics
     }
     
     return lyricsFile
 }

 private extension Optional where Wrapped == [LyricsWord] {
     var orEmpty: [LyricsWord] {
         self ?? []
     }
 }

 
 Example use
 
 Task {
     do {
         let lyrics = try await fetchLyrics(
             artist: "Example Artist",
             title: "Example Song",
             duration: 245
         )
         
         print(lyrics.lines ?? [])
     } catch {
         print("Lyrics error:", error)
     }
 }

 
 
 dot abpve word
 
 import SwiftUI

 struct KaraokeWordView: View {
     let word: LyricsWord
     let isActive: Bool
     
     var body: some View {
         VStack(spacing: 4) {
             Circle()
                 .fill(isActive ? Color.accentColor : Color.clear)
                 .frame(width: 6, height: 6)
             
             Text(word.text)
                 .foregroundStyle(
                     isActive
                     ? Color.primary
                     : Color.secondary
                 )
                 .fontWeight(isActive ? .semibold : .regular)
         }
         .animation(.easeInOut(duration: 0.12), value: isActive)
     }
 }

 
 struct KaraokeLineView: View {
     let line: LyricsLine
     let currentTime: TimeInterval
     
     var body: some View {
         HStack(spacing: 0) {
             ForEach(Array(line.words.orEmpty.enumerated()), id: \.element.id) {
                 index,
                 word in
                 
                 KaraokeWordView(
                     word: word,
                     isActive: isWordActive(
                         word: word,
                         index: index,
                         words: line.words.orEmpty,
                         currentTime: currentTime
                     )
                 )
             }
         }
         .font(.title3)
         .padding(.vertical, 8)
     }
     
     private func isWordActive(
         word: LyricsWord,
         index: Int,
         words: [LyricsWord],
         currentTime: TimeInterval
     ) -> Bool {
         let currentMs = Int(currentTime * 1000)
         
         let effectiveEndMs: Int = {
             if let endMs = word.endMs {
                 return endMs
             }
             
             if index + 1 < words.count {
                 return words[index + 1].startMs
             }
             
             return word.startMs + 1_000
         }()
         
         return currentMs >= word.startMs &&
                currentMs < effectiveEndMs
     }
 }

 
 struct KaraokeLyricsView: View {
     let lyrics: LyricsFile
     let currentTime: TimeInterval
     
     var body: some View {
         ScrollViewReader { proxy in
             ScrollView {
                 LazyVStack(spacing: 18) {
                     ForEach(lyrics.lines.orEmpty) { line in
                         KaraokeLineView(
                             line: line,
                             currentTime: currentTime
                         )
                         .id(line.id)
                     }
                 }
                 .padding()
             }
         }
     }
 }

 private extension Optional where Wrapped == [LyricsLine] {
     var orEmpty: [LyricsLine] {
         self ?? []
     }
 }

 
 
 
 
 
 
 
 
 
 
 */

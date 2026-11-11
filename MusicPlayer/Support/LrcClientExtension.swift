//
//  LRCLIBClient.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/10/02.
//
import Foundation
import SwiftUI
import LRCLIBKit


extension LrcClient {
    
    func lyrics(for info: SongSearchInfo, duration: Double? = nil) async throws -> LyricsRecord {
        
        // ---------------------------------------------------------
        // 1. Strongest attempt:
        //
        // artist + title using /get
        //
        // Do NOT include duration initially.
        // ---------------------------------------------------------
        
        if let artist = info.artist {
            if let result = try? await get(artist: artist, title: info.title) {
                if isGoodMatch(result, info: info) {
                    return result
                }
            }
        }
        
        // ---------------------------------------------------------
        // 2. Search using the strongest generated terms.
        // ---------------------------------------------------------
        
        for searchTerm in info.searchTerms {
            let results = try await search(query: searchTerm)
            if let result = bestMatch(results, info: info) {
                return result
            }
        }
        throw ServerError.searchBothNil
    }
    
    private func get(artist: String, title: String) async throws -> LyricsRecord {
        
        var components = URLComponents(
            url: self.baseURL.appendingPathComponent("get"),
            resolvingAgainstBaseURL: false
        )!
        
        components.queryItems = [
            URLQueryItem(name: "artist_name", value: artist),
            URLQueryItem(name: "track_name", value: title)
        ]
        
        guard let url = components.url else {
            throw ServerError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(lrclibID, forHTTPHeaderField: "Lrclib-App-Id")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ServerError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw ServerError.searchBothNil
        }
        
        return try JSONDecoder().decode(LyricsRecord.self, from: data)
    }
    
    private func search(query: String) async throws -> [LyricsRecord] {
        
        var components = URLComponents(
            url: baseURL.appendingPathComponent("search"),
            resolvingAgainstBaseURL: false
        )!
        
        components.queryItems = [
            URLQueryItem(name: "q", value: query)
        ]
        
        guard let url = components.url else {
            throw ServerError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(lrclibID, forHTTPHeaderField: "Lrclib-App-Id")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
                else {
            throw ServerError.invalidResponse
        }
        
        return try JSONDecoder().decode([LyricsRecord].self, from: data)
    }
    
    private func bestMatch(_ results: [LyricsRecord], info: SongSearchInfo) -> LyricsRecord? {
        guard !results.isEmpty else {
            return nil
        }
        let scored = results.map {($0, score($0, against: info))}
        return scored.sorted { $0.1 > $1.1 }.first?.0
    }
    
    private func isGoodMatch(_ result: LyricsRecord, info: SongSearchInfo) -> Bool {
        score(result, against: info) >= 70
    }
    
    private func score(_ result: LyricsRecord, against info: SongSearchInfo) -> Int {
        
        let wantedTitle = normalize(info.title)
        let returnedTitle = normalize(result.trackName ?? "")
        
        var score = 0
        
        // Exact title match is the most important thing.
        if returnedTitle == wantedTitle {
            score += 70
        } else if returnedTitle.contains(wantedTitle) ||
                    wantedTitle.contains(returnedTitle) {
            score += 45
        } else {
            score += wordOverlap(wantedTitle, returnedTitle) * 10
        }
        
        // Artist match is very useful when we know the artist.
        if let artist = info.artist {
            let wantedArtist = normalize(artist)
            let returnedArtist = normalize(result.artistName ?? "")
            
            if wantedArtist == returnedArtist {
                score += 30
            } else if returnedArtist.contains(wantedArtist) ||
                        wantedArtist.contains(returnedArtist) {
                score += 20
            }
        }
        
        // Prefer records that actually contain lyrics.
        if result.syncedLyrics?.isEmpty == false {
            score += 10
        } else if result.plainLyrics?.isEmpty == false {
            score += 5
        }
        
        return score
    }
    
    private func normalize(_ value: String) -> String {
        var value = value.folding(
            options: [.diacriticInsensitive,.caseInsensitive],
            locale: .current
        )
        
        value = value
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "’",  with: "'")
        
        value = value.replacingOccurrences(
            of: #"[^a-zA-Z0-9\s]"#,
            with: " ",
            options: .regularExpression
        )
        
        value = value.replacingOccurrences(
            of: #"\s+"#,
            with: " ",
            options: .regularExpression
        )
        
        return value.trim().lowercased()
    }
    
    private func wordOverlap(_ lhs: String, _ rhs: String) -> Int {
        let lhsWords = Set(lhs.split(separator: " ").map(String.init))
        let rhsWords = Set(rhs.split(separator: " ").map(String.init))
        return lhsWords.intersection(rhsWords).count
    }
    
    // see: https://lrclib.net/
    // https://lrclib.net/docs
    
    func findLyrics(_ artist: Artist) async throws -> LyricsRecord? {
        guard let name = artist.artistName, let track = artist.trackName else {
            return nil
        }
        do {
            let durationSec = artist.trackTimeMillis.map { UInt($0 / 1000) }
            return try await getLyrics(
                trackName: track,
                artistName: name,
                albumName: artist.collectionName,
                duration: durationSec
            )
        } catch let LRCLIBKit.ServerError.apiError(error, retryAfter: _) where error.statusCode == 404 {
            return nil
        }
    }
    
    // just for testing
    func test() async {
        print("----> in test ")
        do {
            let lyricsRecord = try await getLyrics(id: 36497565)
            /*
             ----> test lyricsRecord: LyricsRecord(id: 36497565, name: Optional("Diffuse"), trackName: Optional("Diffuse"), artistName: Optional("acloudyskye"), albumName: Optional("In a while this will all be gone"), duration: Optional(227.0), instrumental: Optional(false), hasWordSync: Optional(true),
             */
  //          print("\n----> test lyricsRecord: \(lyricsRecord)\n")
        } catch {
            print(error)
        }
    }
    
}

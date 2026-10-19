//
//  LRCLIBClient.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/10/02.
//
import Foundation
import SwiftUI


struct LRCLIBLyrics: Decodable {
    let id: Int
    let name: String
    let trackName: String
    let artistName: String
    let albumName: String?
    let duration: Double?
    let instrumental: Bool
    let plainLyrics: String?
    let syncedLyrics: String?
}

enum LRCLIBError: Error {
    case invalidURL
    case notFound
    case invalidResponse
}

final class LRCLIBClient {
    private let baseURL = URL(string: "https://lrclib.net/api")!
    let lrclibid = "uffDOEor4luWEl3ltIARG5BFdaw29uImqIKBTIHVBYY"

    func lyrics(for info: SongSearchInfo, duration: Double? = nil) async throws -> LRCLIBLyrics {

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
        throw LRCLIBError.notFound
    }
    
    // MARK: - /api/get

    private func get(artist: String, title: String) async throws -> LRCLIBLyrics {

        var components = URLComponents(
            url: baseURL.appendingPathComponent("get"),
            resolvingAgainstBaseURL: false
        )!

        components.queryItems = [
            URLQueryItem(name: "artist_name", value: artist),
            URLQueryItem(name: "track_name", value: title)
        ]

        guard let url = components.url else {
            throw LRCLIBError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(lrclibid, forHTTPHeaderField: "Lrclib-App-Id")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LRCLIBError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw LRCLIBError.notFound
        }

        return try JSONDecoder().decode(LRCLIBLyrics.self, from: data)
    }

    // MARK: - /api/search

    private func search(query: String) async throws -> [LRCLIBLyrics] {

        var components = URLComponents(
            url: baseURL.appendingPathComponent("search"),
            resolvingAgainstBaseURL: false
        )!

        components.queryItems = [
            URLQueryItem(name: "q", value: query)
        ]

        guard let url = components.url else {
            throw LRCLIBError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(lrclibid, forHTTPHeaderField: "Lrclib-App-Id")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else {
            throw LRCLIBError.invalidResponse
        }

        return try JSONDecoder().decode([LRCLIBLyrics].self, from: data)
    }

    // MARK: - Matching

    private func bestMatch(_ results: [LRCLIBLyrics], info: SongSearchInfo) -> LRCLIBLyrics? {
        guard !results.isEmpty else {
            return nil
        }
        let scored = results.map {($0, score($0, against: info))}
        return scored.sorted { $0.1 > $1.1 }.first?.0
    }

    private func isGoodMatch(_ result: LRCLIBLyrics, info: SongSearchInfo) -> Bool {
        score(result, against: info) >= 70
    }

    private func score(_ result: LRCLIBLyrics, against info: SongSearchInfo) -> Int {

        let wantedTitle = normalize(info.title)
        let returnedTitle = normalize(result.trackName)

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
            let returnedArtist = normalize(result.artistName)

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
}




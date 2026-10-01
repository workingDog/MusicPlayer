//
//  SongSearchParser.swift
//  Musak
//
//  Created by Ringo Wathelet on 2026/09/26.
//
import Foundation
import SwiftUI


struct SongSearchInfo {
    let title: String
    let artist: String?

    /// Search strings, strongest first.
    let searchTerms: [String]

    init(title: String, artist: String? = nil, searchTerms: [String] = []) {
        self.title = title
        self.artist = artist
        self.searchTerms = searchTerms
    }

    init(title: String, folderName: String) {
        let parsed = Self.parse(title: title, folderName: folderName)
        self.title = parsed.title
        self.artist = parsed.artist
        self.searchTerms = parsed.searchTerms
    }

    static func parse(title originalTitle: String, folderName: String) -> SongSearchInfo {
        var title = cleanTitle(originalTitle)
        var artist: String?
        
        // Remove leading track number first.
        //
        // (01) [Santana] All Ever Wanted
        //        ↓
        // [Santana] All Ever Wanted
        title = removeLeadingTrackNumber(from: title)

        // ---------------------------------------------------------
        // 1. [Artist] Title
        //
        // (01) [Santana] Evil Ways
        // ---------------------------------------------------------

        let bracketPattern = #"^\s*\[\s*(.+?)\s*\]\s*(.+)$"#

        if let match = firstMatch(bracketPattern, in: title) {
            artist = cleanArtist(match[1])
            title = cleanTitle(match[2])
        }

        // ---------------------------------------------------------
        // 2. Artist - Title
        //
        // Josh Groban - February Song
        // Darren Hayes - Insatiable
        // Eddie Cochran - C'mon Everybod
        //
        // We only use this when the left side doesn't look like
        // a track number.
        // ---------------------------------------------------------

        if artist == nil,
           let parts = splitArtistTitle(title),
           !looksLikeTrackNumber(parts.artist) {
            artist = cleanArtist(parts.artist)
            title = cleanTitle(parts.title)
        }

        // ---------------------------------------------------------
        // 3. Number - Artist - Title
        //
        // 001 - Village People - Y.M.C.A.
        // 018 - Michael Jackson - Don't Stop 'Til You Get Enough
        // 04  Ian Dury And The Blockheads - Hit Me With Your Rhythm Stick
        // ---------------------------------------------------------

        if artist == nil,
           let parts = splitNumberArtistTitle(title) {
            artist = cleanArtist(parts.artist)
            title = cleanTitle(parts.title)
        }

        // ---------------------------------------------------------
        // 4. Number - Title - Artist
        //
        // 09 - I Feel So Bad - Elvis Presley
        // 01 - The Wild One (Real Wild Child) - Johnny O'Keefe & The Dee Jays
        //
        // This is deliberately weaker than the Artist - Title form.
        // ---------------------------------------------------------

        if artist == nil,
           let parts = splitNumberTitleArtist(title),
           looksLikeArtist(parts.artist) {
            artist = cleanArtist(parts.artist)
            title = cleanTitle(parts.title)
        }

        // ---------------------------------------------------------
        // 5. Remove remaining track-number prefixes.
        //
        // 01 - Drive
        // 08 How Do You Sleep_
        // 204-pink_floyd-vera
        // 1-13 Love Me
        // 3-21 Tiger Man
        // ---------------------------------------------------------

        title = removeLeadingTrackNumber(from: title)

        // ---------------------------------------------------------
        // 6. Folder can provide an artist.
        //
        // REM - Automatic For The People
        // Queen - Absolute Greatest
        // CD1 - John Mellencamp
        // CD2 - Bon Scott
        //
        // A simple folder such as "Peter Allen" is also useful,
        // but is treated as a weaker candidate.
        // ---------------------------------------------------------

        let folderArtist = artistFromFolder(folderName)

        if artist == nil, let folderArtist {
            artist = folderArtist
        }

        // ---------------------------------------------------------
        // 7. Build search terms.
        //
        // The first is the most specific.
        // ---------------------------------------------------------

        var searchTerms: [String] = []

        if let artist, !artist.isEmpty {
            searchTerms.append("\(artist) \(title)")
        }

        // If the folder itself contains useful information, it can
        // be a valuable fallback search without pretending that the
        // folder is definitely the artist.
        let cleanedFolder = cleanFolderForSearch(folderName)

        if !cleanedFolder.isEmpty {
            let folderSearch = "\(cleanedFolder) \(title)"

            if !searchTerms.contains(folderSearch) {
                searchTerms.append(folderSearch)
            }
        }

        // Finally, title alone.
        if !title.isEmpty && !searchTerms.contains(title) {
            searchTerms.append(title)
        }

        return SongSearchInfo(title: title, artist: artist, searchTerms: searchTerms)
    }

    // MARK: - Parsing helpers

    private static func cleanTitle(_ value: String) -> String {
        var value = value
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "`", with: "'")
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")

        value = value.replacingOccurrences(
            of: #"\s+"#,
            with: " ",
            options: .regularExpression
        )

        return value.trim()
    }

    private static func cleanArtist(_ value: String) -> String {
        cleanTitle(value)
    }

    private static func removeLeadingTrackNumber(from value: String) -> String {
        var value = value

        // Examples:
        //
        // 01 - Drive
        // 01  Drive
        // 001 - Drive
        // 01. Drive
        // 01-Drive
        // 204-pink_floyd-vera
        // 1-13 Love Me
        // 3-21 Tiger Man
        // (01) Drive
        //
        value = value.replacingOccurrences(
            of: #"^\s*\(\d{1,3}\)\s*"#,
            with: "",
            options: .regularExpression
        )

        // Disc-track notation, e.g. 1-13, 3-21.
        value = value.replacingOccurrences(
            of: #"^\s*\d{1,2}-\d{1,3}\s*"#,
            with: "",
            options: .regularExpression
        )

        // Ordinary track number.
        value = value.replacingOccurrences(
            of: #"^\s*\d{1,3}\s*(?:[-.]|\s)\s*"#,
            with: "",
            options: .regularExpression
        )

        return value.trim()
    }

    private static func splitArtistTitle(_ value: String) -> (artist: String, title: String)? {
        guard let range = value.range(of: " - ") else {
            return nil
        }

        let left = String(value[..<range.lowerBound]).trim()

        let right = String(value[range.upperBound...]).trim()

        guard !left.isEmpty, !right.isEmpty else {
            return nil
        }

        // Don't treat things such as "1976 - Hotel California"
        // as Artist - Title.
        guard !looksLikeYear(left) else {
            return nil
        }

        return (left, right)
    }

    private static func splitNumberArtistTitle(_ value: String) -> (artist: String, title: String)? {
        let pattern = #"^\s*\d{1,3}\s*[-.]?\s+(.+?)\s+-\s+(.+)$"#

        guard let match = firstMatch(pattern, in: value) else {
            return nil
        }

        let artist = match[1]
        let title = match[2]

        guard !artist.isEmpty, !title.isEmpty else {
            return nil
        }

        return (artist, title)
    }

    private static func splitNumberTitleArtist(_ value: String) -> (title: String, artist: String)? {
        let pattern = #"^\s*\d{1,3}\s*[-.]?\s+(.+?)\s+-\s+(.+)$"#

        guard let match = firstMatch(pattern, in: value) else {
            return nil
        }

        return (match[1], match[2])
    }

    private static func artistFromFolder(_ folder: String) -> String? {
        var folder = cleanTitle(folder)

        // CD1 - John Mellencamp
        // CD2 - Bon Scott
        folder = folder.replacingOccurrences(
            of: #"^(?:CD|Disc)\s*\d+\s*[-–—]\s*"#,
            with: "",
            options: .regularExpression
        )

        // Things which are clearly not artist names.
        guard !isGenericFolder(folder) else {
            return nil
        }

        // Year-prefixed folders are normally albums.
        if looksLikeYear(folder) {
            return nil
        }

        // Artist - Album
        //
        // REM - Automatic For The People
        // Queen - Absolute Greatest
        // Pink - The Truth About Love
        // Ed Sheeran - x (Deluxe Edition)
        //
        if let range = folder.range(of: " - ") {
            let possibleArtist = String(folder[..<range.lowerBound]).trim()

            if !possibleArtist.isEmpty,
               !looksLikeYear(possibleArtist),
               !isGenericFolder(possibleArtist) {
                return possibleArtist
            }
        }

        // A simple folder name can be an artist:
        //
        // Keith Urban
        // Roxette
        // Pavarotti
        // Johnny Cash
        //
        // But this is inherently ambiguous. We only return it when
        // it looks like a plausible artist rather than an album/
        // collection name.
        if looksLikeArtist(folder) {
            return folder
        }

        return nil
    }

    private static func cleanFolderForSearch(_ folder: String) -> String {
        var folder = cleanTitle(folder)

        folder = folder.replacingOccurrences(
            of: #"^(?:CD|Disc)\s*\d+\s*[-–—]\s*"#,
            with: "",
            options: .regularExpression
        )

        guard !isGenericFolder(folder) else {
            return ""
        }

        // Remove obvious year prefixes from folder searches.
        folder = folder.replacingOccurrences(
            of: #"^$begin:math:text$\?\\d\{4\}$end:math:text$?\s*[-.]?\s*"#,
            with: "",
            options: .regularExpression
        )

        return folder.trim()
    }

    private static func isGenericFolder(_ value: String) -> Bool {
        let normalized = value.lowercased().trim()

        let generic = [
            "misc",
            "cd",
            "disc",
            "playlist",
            "newplaylist",
            "aussie classics",
            "rock 'n' roll",
            "rock n roll"
        ]

        if generic.contains(normalized) {
            return true
        }

        if normalized.range(
            of: #"^(?:cd|disc)\s*\d+(?:\s*$begin:math:text$\.\*$end:math:text$)?$"#,
            options: .regularExpression
        ) != nil {
            return true
        }

        return false
    }

    private static func looksLikeYear(_ value: String) -> Bool {
        value.range(
            of: #"^\s*$begin:math:text$\?\\d\{4\}$end:math:text$?(?:\s|[-.])"#,
            options: .regularExpression
        ) != nil
    }

    private static func looksLikeTrackNumber(_ value: String) -> Bool {
        value.range(
            of: #"^\s*\d{1,3}(?:[-.]\d{1,3})?\s*$"#,
            options: .regularExpression
        ) != nil
    }

    private static func looksLikeArtist(_ value: String) -> Bool {
        let value = value.trim()

        guard !value.isEmpty else {
            return false
        }

        guard !isGenericFolder(value) else {
            return false
        }

        guard !looksLikeYear(value) else {
            return false
        }

        // These are clearly album/collection-like.
        let albumWords = [
            "greatest hits",
            "greatest",
            "essentials",
            "best of",
            "collection",
            "discography",
            "soundtrack",
            "volume",
            "vol.",
            "deluxe edition",
            "remastered",
            "live",
            "album"
        ]

        let lower = value.lowercased()

        if albumWords.contains(where: { lower.contains($0) }) {
            return false
        }

        return true
    }

    private static func firstMatch(_ pattern: String, in value: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return nil
        }

        let range = NSRange(value.startIndex..., in: value)

        guard let match = regex.firstMatch(in: value, range: range) else {
            return nil
        }

        return (0..<match.numberOfRanges).compactMap { index in
            let range = match.range(at: index)

            guard range.location != NSNotFound,
                  let swiftRange = Range(range, in: value)
            else {
                return nil
            }

            return String(value[swiftRange])
        }
    }
}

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

        components.queryItems = [ URLQueryItem(name: "q", value: query) ]

        guard let url = components.url else {
            throw LRCLIBError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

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




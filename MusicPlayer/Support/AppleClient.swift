//
//  AppleClient.swift
//
//  Created by Ringo Wathelet on 2026/09/21.
//
//
//  AppleClient.swift
//  MusicRadio
//
//  Created by Ringo Wathelet on 2025/11/02.
//
import Foundation
import UIKit
import SwiftUI


enum APIError: Swift.Error, LocalizedError {
    
    case unknown, apiError(reason: String), parserError(reason: String), networkError(from: URLError)
    
    var errorDescription: String? {
        switch self {
        case .unknown: return "Unknown error"
        case .apiError(let reason), .parserError(let reason): return reason
        case .networkError(let from): return from.localizedDescription
        }
    }
}

struct AppleClientKey: EnvironmentKey {
    static let defaultValue = AppleClient()
}

extension EnvironmentValues {
    var appleClient: AppleClient {
        get { self[AppleClientKey.self] }
        set { self[AppleClientKey.self] = newValue }
    }
}

struct AppleClient {

    // artists
    let itunesServer = URL(string: "https://itunes.apple.com/search")!
    
    let decoder = JSONDecoder()
    
    init() {
        decoder.dateDecodingStrategy = .iso8601
    }
    
    static func defaultRadioImg() -> UIImage {
        UIImage(named: "radio")!
    }
    
    func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        
        switch http.statusCode {
            case 200..<300: return
            case 401: throw APIError.apiError(reason: "Unauthorized")
            case 402: throw APIError.apiError(reason: "Quota exceeded")
            case 403: throw APIError.apiError(reason: "Resource forbidden")
            case 404: throw APIError.apiError(reason: "Resource not found")
            case 429: throw APIError.apiError(reason: "Requesting too quickly")
            case 405..<500: throw APIError.apiError(reason: "Client error")
            case 500..<600: throw APIError.apiError(reason: "Server error")
            default: throw APIError.networkError(from: URLError(.badServerResponse))
        }
    }
    
    // Fetch the artist and artwork from iTunes
    func fetchArtist(for queryText: String, tries: Int = 0) async throws -> Artist? {
        
        var components = URLComponents(
            url: itunesServer,
            resolvingAgainstBaseURL: false
        )!

        components.queryItems = [
            URLQueryItem(name: "term", value: queryText),
            URLQueryItem(name: "country", value: "US"),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "1")
        ]
        
        guard let url = components.url else { return nil }
        
        let request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData
        )
        
        do {
            // Fetch data from the local iTunes
            let (data, response) = try await URLSession.shared.data(for: request)
            
            try validate(response)
            
            let arts = try decoder.decode(iTunesInfo.self, from: data)
            
            guard var artist = arts.results?.first else {
                return nil
            }
            
            // make sure all are https
            artist.artistViewURL = artist.artistViewURL.replacingOccurrences(of: "http://", with: "https://")
            artist.collectionViewURL = artist.collectionViewURL.replacingOccurrences(of: "http://", with: "https://")
            artist.trackViewURL = artist.trackViewURL.replacingOccurrences(of: "http://", with: "https://")
            artist.previewURL = artist.previewURL?.replacingOccurrences(of: "http://", with: "https://")
            artist.artworkUrl100 = artist.artworkUrl100?.replacingOccurrences(of: "http://", with: "https://")
            artist.artworkUrl30 = artist.artworkUrl30?.replacingOccurrences(of: "http://", with: "https://")
            artist.artworkUrl60 = artist.artworkUrl60?.replacingOccurrences(of: "http://", with: "https://")
            
            if let artwork = artist.artworkUrl100 {
                // Replace "100x100" with "600x600" for high-resolution image
                let artworkUrlString: String = artwork.replacingOccurrences(of: "100x100", with: "600x600")
                
                guard let artworkUrl = URL(string: artworkUrlString) else { return nil }
                
                // Fetch the artwork image data
                let (imageData, imageResponse) = try await URLSession.shared.data(from: artworkUrl)
                
                try validate(imageResponse)
                
                // add the imageData to the artist
                artist.imageData = imageData
                return artist
            }
            
        } catch {
            AppLogger.logPublic(error)
        }
        return nil
    }

}


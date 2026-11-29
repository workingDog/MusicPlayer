//
//  Utility.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/29.
//
import Foundation
import SwiftUI
import CryptoKit


enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case japanese = "ja"
    
    var id: Self { self }
    
    var displayName: String {
        switch self {
        case .english: "English"
        case .japanese: "日本語"
        }
    }
    
    var title: LocalizedStringKey {
        switch self {
        case .english: "language.english"
        case .japanese: "language.japanese"
        }
    }
    
    static var systemDefault: String {
        for language in Locale.preferredLanguages {
            if language.hasPrefix("ja") { return Self.japanese.rawValue }
            if language.hasPrefix("en") { return Self.english.rawValue }
        }
        return Self.english.rawValue
    }
    
}

struct Utility {
    
    static func sha256(of url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
    
}

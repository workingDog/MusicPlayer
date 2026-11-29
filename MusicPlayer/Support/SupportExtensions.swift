//
//  Extensions.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/28.
//
import Foundation
import SwiftUI
import AVFoundation


#if os(macOS)
import AppKit
#endif

extension View {
    @ViewBuilder
    func noAutoCapitalization() -> some View {
#if os(iOS)
        self.textInputAutocapitalization(.never)
#else
        self
#endif
    }
}

extension URL {
    
    func audioDuration() async throws -> Double {
        let asset = AVURLAsset(url: self)
        let duration = try await asset.load(.duration)
        return duration.seconds
    }
    
}

extension String {
    
    func trim() -> String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    func trimLowercased() -> String {
        trim().lowercased()
    }
    
}

extension Date {
    
    func fileTimestamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: self)
    }
    
}

extension Color {
    
    func rgba() -> (r: Double, g: Double, b: Double, a: Double)? {
        let uiColor = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        
        guard uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return nil
        }
        
        return (Double(r), Double(g), Double(b), Double(a))
    }
    
    init(red: Int, green: Int, blue: Int, opacity: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double(red) / 255.0,
            green: Double(green) / 255.0,
            blue: Double(blue) / 255.0,
            opacity: opacity
        )
    }
    
    func rgbString() -> String {
        guard let c = rgba() else { return "unknown" }
        return "Color(red: \(Int(c.r * 255)), green: \(Int(c.g * 255)), blue: \(Int(c.b * 255)), opacity: \(c.a))"
    }
    
}

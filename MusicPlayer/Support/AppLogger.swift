//
//  AppLogger.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/01/07.
//
import OSLog


enum AppLogger {
    
    static let subsystem = Bundle.main.bundleIdentifier!
    static let app = Logger(subsystem: subsystem, category: "app")
    
    static func logPrivate(
        _ error: Error,
        function: String = #function,
        file: String = #fileID,
        line: Int = #line
    ) {
        app.error("\(file):\(line) \(function) — \(error, privacy: .private)")
        
        #if DEBUG
        print("❌ \(file):\(line) \(function) — \(error)")
        #endif
    }
    
    static func logPublic(
        _ error: Error,
        function: String = #function,
        file: String = #fileID,
        line: Int = #line
    ) {
        logPublic("", error, function: function, file: file, line: line)
    }
    
    static func logPublic(
        _ message: String,
        _ error: Error,
        function: String = #function,
        file: String = #fileID,
        line: Int = #line
    ) {
        app.error("\(file):\(line) \(function) — \(message, privacy: .public) — \(error, privacy: .public)")
        
        #if DEBUG
        print("❌ \(file):\(line) \(function) — \(message) — \(error)")
        #endif
    }
}

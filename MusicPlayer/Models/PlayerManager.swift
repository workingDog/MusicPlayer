//
//  PlayerManager.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//

import Foundation
import SwiftUI
import AVKit
import AVFoundation


enum PlayerState: Equatable {
    case stopped
    case playing
    case paused
}

enum PlaybackSpeed: Int, CaseIterable, Identifiable {
    case seventy = 70
    case eightyFive = 85
    case one = 100
    case oneFifteen = 115
    case oneThirty = 130

    var id: Self { self }

    var value: Float {
        Float(rawValue) / 100.0
    }

    var title: LocalizedStringKey {
        switch self {
            case .seventy:    "Very Slow"
            case .eightyFive: "Slow"
            case .one:        "Normal"
            case .oneFifteen: "Fast"
            case .oneThirty:  "Very Fast"
        }
    }
    
    var symbol: String {
        switch self {
            case .seventy:    "tortoise.fill"
            case .eightyFive: "tortoise"
            case .one:        "play.fill"
            case .oneFifteen: "hare"
            case .oneThirty:  "hare.fill"
        }
    }
}

@MainActor
@Observable
final class PlayerManager: NSObject, AVAudioPlayerDelegate {
    
    var currentPracticeSong: PracticeSong?

    var state: PlayerState = .stopped
    
    var onSongFinished: (() -> Void)?
    
    private var externalFileURL: URL?
    
    var playbackRate: PlaybackSpeed = .one {
        didSet {
            player?.rate = playbackRate.value
        }
    }
    
    var currentTime: TimeInterval {
        player?.currentTime ?? 0
    }

    var duration: TimeInterval {
        player?.duration ?? 0
    }

    var progress: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }

    var isPlaying: Bool {
        state == .playing
    }
    
    private var player: AVAudioPlayer?

    override init() {
        super.init()
        configureAudioSession()
    }
    
    func setSong(_ practiceSong: PracticeSong) {
        stop()
        currentPracticeSong = practiceSong

        do {
            let song = practiceSong.song
            let url: URL

            if song.isExternal {
                guard let externalURL = song.externalURL else {
                    print("Could not resolve external file:", song.filename)
                    return
                }
                externalFileURL = externalURL
                let _ = externalURL.startAccessingSecurityScopedResource()
                url = externalURL
            } else {
                url = song.fileURL
            }

            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.enableRate = true
            player?.prepareToPlay()

        } catch {
            print("setSong error:", error)
            stop()
        }
    }
    
    func play() {
        guard let player else { return }
        player.rate = playbackRate.value
        player.play()
        state = .playing
    }
    
    func pause() {
        player?.pause()
        state = .paused
    }
    
    func stop() {
        player?.stop()
        player = nil
        state = .stopped
        
        if let externalFileURL {
            externalFileURL.stopAccessingSecurityScopedResource()
            self.externalFileURL = nil
        }
    }
    
    func restart() {
        seek(to: 0)
        play()
    }

    func togglePlayback() {
        if state == .playing {
            pause()
        } else {
            play()
        }
    }
    
    func jumpBack(seconds: TimeInterval = 10) {
        let value = max(currentTime - seconds, 0)
        seek(to: value)
    }
    
    func jumpForward(seconds: TimeInterval = 10) {
        let value = min(currentTime + seconds, duration)
        seek(to: value)
    }
    
    func seek(to seconds: TimeInterval) {
        guard let player else { return }
        player.currentTime = seconds
    }

    private func configureAudioSession() {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback)
                try session.setActive(true) // will no longer run on main thread
            } catch {
                print("----> configureAudioSession error: \(error)")
            }
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        state = .stopped
        player.currentTime = 0
        onSongFinished?()
    }

}


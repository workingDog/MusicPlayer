//
//  PlayerManager.swift
//  MusicPlayer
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

@MainActor
@Observable
final class PlayerManager {
    
    let audio = AudioController()

    var currentSong: LibrarySong?
    private var loadedSong: LibrarySong?

    var state: PlayerState = .stopped
    
    var currentPracticeSong: PracticeSong?

    var onSongFinished: (() -> Void)?

    var currentTime: TimeInterval {
        audio.currentTime
    }

    var duration: TimeInterval {
        audio.duration
    }

    var progress: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }

    var isPlaying: Bool {
        state == .playing
    }

    var isCurrentSongLoaded: Bool {
        loadedSong === currentSong
    }

    var equalizerBands: [Band] {
        audio.bands
    }

    var selectedPreset: Preset {
        get { audio.selectedPreset }
        set { audio.apply(newValue)}
    }

    private var securityScopedURL: URL?
    
    private var customGains: [Float] {
        get {
            guard let data = UserDefaults.standard.data(forKey: "customEQGains"),
                  let gains = try? JSONDecoder().decode([Float].self, from: data) else {
                return Array(repeating: 0, count: audio.bands.count)
            }
            return gains
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            UserDefaults.standard.set(data, forKey: "customEQGains")
        }
    }

    init() {
        audio.onPlaybackFinished = { [weak self] in
            guard let self, self.state == .playing else { return }
            self.state = .stopped
            self.onSongFinished?()
        }
    }
    
    func setCustomGain(_ gain: Float, at index: Int) {
        audio.setGain(gain, at: index)
        customGains = audio.bands.map(\.gain)
    }

    func setSong(_ song: LibrarySong) {
        stop()
        do {
            try song.withFileURL { url in
                try audio.load(url: url)
            }
            
            song.duration = audio.duration
            
            loadedSong = song
            currentSong = song
        } catch {
            loadedSong = nil
            currentSong = song
            print("setSong song:", song.title)
            print("setSong error:", error)
        }
    }

    func play() {
        do {
            try audio.play()
            state = .playing
        } catch {
            print("Play error:", error)
        }
    }

    func pause() {
        audio.pause()
        state = .paused
    }

    func stop() {
        audio.stop()
        state = .stopped
    }

    func restart() {
        audio.seek(to: 0)
        play()
    }

    func togglePlayback() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func jumpBack(seconds: TimeInterval = 10) {
        audio.seek(to: max(currentTime - seconds, 0))
    }

    func jumpForward(seconds: TimeInterval = 10) {
        audio.seek(to: min(currentTime + seconds, duration))
    }

    func seek(to seconds: TimeInterval) {
        audio.seek(to: seconds)
    }

    func setEqualizerGain(_ gain: Float, at index: Int) {
        audio.setGain(gain, at: index)
    }

    func applyEqualizerPreset(_ preset: Preset) {
        audio.apply(preset)
    }

    isolated deinit {
        securityScopedURL?.stopAccessingSecurityScopedResource()
    }
}

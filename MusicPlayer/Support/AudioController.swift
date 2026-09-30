//
//  AudioController.swift
//  Musak
//
//  Created by Ringo Wathelet on 2026/09/28.
//
import AVFoundation
import Observation



struct Band: Identifiable {
    let id: Int
    let frequency: Float
    var gain: Float
}

enum Preset: String, CaseIterable, Identifiable {
    case flat = "Flat"
    case bassBoost = "Bass"
    case trebleBoost = "Treble"
    case vocal = "Vocal"
    case rock = "Rock"

    var id: Self { self }

    var gains: [Float] {
        switch self {
            case .flat: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
            case .bassBoost: [8, 7, 5, 3, 1, 0, 0, 0, 0, 0]
            case .trebleBoost: [0, 0, 0, 0, 0, 1, 3, 5, 7, 8]
            case .vocal: [-3, -2, -1, 2, 4, 4, 3, 1, 0, -1]
            case .rock: [5, 4, 2, -1, -2, 1, 3, 5, 5, 4]
        }
    }
}

@MainActor
@Observable
final class AudioController {

    private let engine: AVAudioEngine
    private let playerNode: AVAudioPlayerNode
    private let equalizer: AVAudioUnitEQ
    private let varispeed = AVAudioUnitVarispeed()

    private let frequencies: [Float] = [
        32, 63, 125, 250, 500,
        1_000, 2_000, 4_000, 8_000, 16_000
    ]

    private var audioFile: AVAudioFile?
    private var scheduledFile = false

    private var position: TimeInterval = 0
    private var playbackStartedAt: Date?
    
    @ObservationIgnored
    private let defaults = UserDefaults.standard
    
    @ObservationIgnored
    var onPlaybackFinished: (() -> Void)?

    var playbackRate: Float = 1 {
        didSet {
            let newRate = min(max(playbackRate, 0.5), 2.0)

            if isPlaying {
                position = currentTime
                playbackStartedAt = Date()
            }

            playbackRate = newRate
            varispeed.rate = newRate
        }
    }

    var selectedPreset: Preset {
        didSet {
            defaults.set(selectedPreset.rawValue, forKey: "audioPreset")
            applyGains(for: selectedPreset)
        }
    }

    var bands: [Band]

    var isPlaying: Bool {
        playerNode.isPlaying
    }

    var duration: TimeInterval {
        guard let audioFile else { return 0 }
        return Double(audioFile.length) / audioFile.processingFormat.sampleRate
    }

    var currentTime: TimeInterval {
        guard isPlaying, let playbackStartedAt else {
            return position
        }
        let elapsed = Date().timeIntervalSince(playbackStartedAt)
        return min(position + elapsed * Double(playbackRate), duration)
    }
    
    init() {
        // Initialize every stored property first.
        self.engine = AVAudioEngine()
        self.playerNode = AVAudioPlayerNode()
        self.equalizer = AVAudioUnitEQ(numberOfBands: 10)

        let savedValue = UserDefaults.standard.string(forKey: "audioPreset")

        self.selectedPreset = Preset(rawValue: savedValue ?? "") ?? .bassBoost

        self.bands = self.frequencies.enumerated().map { index, frequency in
            Band(id: index, frequency: frequency, gain: 0)
        }

        // All stored properties are initialized now.
        configureEqualizer()
        configureGraph()
        applyGains(for: selectedPreset)
    }

    private func applyGains(for preset: Preset) {
        for (index, gain) in preset.gains.enumerated() {
            guard equalizer.bands.indices.contains(index) else {
                continue
            }
            equalizer.bands[index].gain = gain
            bands[index].gain = gain
        }
    }

    private func configureEqualizer() {
        for (index, band) in equalizer.bands.enumerated() {
            band.frequency = frequencies[index]
            band.bandwidth = 1.0
            band.filterType = .parametric
            band.gain = 0
            band.bypass = false
        }
    }

    private func configureGraph() {
        engine.attach(playerNode)
        engine.attach(varispeed)
        engine.attach(equalizer)
        do {
            try connect(playerNode, to: varispeed)
            try connect(varispeed, to: equalizer)
            try connect(equalizer, to: engine.mainMixerNode)

            engine.prepare()
        } catch {
            print("Audio graph error:", error)
        }
    }

    private func connect(_ source: AVAudioNode, to destination: AVAudioNode) throws {
#if targetEnvironment(macCatalyst)
        if #available(macCatalyst 27.0, *) {
            try engine.connectNode(source, to: destination, format: nil)
        } else {
            engine.connect(source, to: destination, format: nil)
        }
#else
        engine.connect(source, to: destination, format: nil)
#endif
    }

    func load(url: URL) throws {
        stop()
        audioFile = try AVAudioFile(forReading: url)
        position = 0
        scheduledFile = false
    }

    func play() throws {
        guard let audioFile else { return }
        configureAudioSession()
        if !engine.isRunning {
            try engine.start()
        }
        if !scheduledFile {
            let sampleRate = audioFile.processingFormat.sampleRate
            let startFrame = AVAudioFramePosition(position * sampleRate)
            let remainingFrames = audioFile.length - startFrame

            guard remainingFrames > 0 else {
                position = 0
                return
            }

            playerNode.scheduleSegment(
                audioFile,
                startingFrame: startFrame,
                frameCount: AVAudioFrameCount(remainingFrames),
                at: nil
            ) {
                Task { @MainActor in
                    self.handlePlaybackFinished()
                }
            }

            scheduledFile = true
        }

        varispeed.rate = playbackRate
        playbackStartedAt = Date()
        try playerNode.playAudio() // iOS27
        // playerNode.play()
    }

    func pause() {
        guard isPlaying else { return }

        position = currentTime
        playbackStartedAt = nil
        playerNode.pause()
    }

    func stop() {
        playerNode.stop()
        engine.pause()

        position = 0
        playbackStartedAt = nil
        scheduledFile = false
    }

    func seek(to time: TimeInterval) {
        guard let audioFile else { return }

        let wasPlaying = isPlaying

        playerNode.stop()
        scheduledFile = false
        playbackStartedAt = nil

        position = min(max(time, 0), duration)

        guard wasPlaying else { return }

        do {
            try play()
        } catch {
            print("Seek playback error:", error)
        }

        _ = audioFile
    }

    func setGain(_ gain: Float, at index: Int) {
        guard bands.indices.contains(index),
              equalizer.bands.indices.contains(index)
        else {
            return
        }

        let value = min(max(gain, -12), 12)

        bands[index].gain = value
        equalizer.bands[index].gain = value
        selectedPreset = .flat
    }

    func apply(_ preset: Preset) {
        selectedPreset = preset

        for (index, gain) in preset.gains.enumerated() {
            guard bands.indices.contains(index) else { continue }

            bands[index].gain = gain
            equalizer.bands[index].gain = gain
        }
    }

    private func handlePlaybackFinished() {
        position = 0
        playbackStartedAt = nil
        scheduledFile = false
        playerNode.stop()
        onPlaybackFinished?()
    }

    private func configureAudioSession() {
#if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
        } catch {
            print("Audio session error:", error)
        }
#endif
    }
}

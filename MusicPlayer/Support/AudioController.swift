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
    case custom = "Custom"
    case bassBoost = "Bass"
    case trebleBoost = "Treble"
    case vocal = "Vocal"
    case rock = "Rock"

    var id: Self { self }

    var gains: [Float] {
        switch self {
            case .custom: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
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
    
    @ObservationIgnored
    private let defaults = UserDefaults.standard

    private let engine: AVAudioEngine
    private let playerNode: AVAudioPlayerNode
    private let equalizer: AVAudioUnitEQ

    private let frequencies: [Float] = [
        32, 63, 125, 250, 500,
        1_000, 2_000, 4_000, 8_000, 16_000
    ]

    private var audioFile: AVAudioFile?
    private var scheduledFile = false
    private var audioSessionConfigured = false

    private var playbackGeneration = 0
    private var position: TimeInterval = 0
    private var playbackStartedAt: Date?
    
    @ObservationIgnored
    var onPlaybackFinished: (() -> Void)?

    var selectedPreset: Preset {
        didSet {
            defaults.set(selectedPreset.rawValue, forKey: "audioPreset")
            applyGains(for: selectedPreset)
        }
    }

    var bands: [Band]
    
    var presetGains: [Preset: [Float]]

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
        return min(position + elapsed, duration)
    }
    
    init() {
        var gains = Dictionary(uniqueKeysWithValues: Preset.allCases.map { ($0, $0.gains) })

        if let data = UserDefaults.standard.data(forKey: "customEQGains"),
           let savedGains = try? JSONDecoder().decode([Float].self, from: data),
           savedGains.count == frequencies.count {
            gains[.custom] = savedGains
        }

        presetGains = gains

        let savedValue = UserDefaults.standard.string(forKey: "audioPreset")
        selectedPreset = Preset(rawValue: savedValue ?? "") ?? .custom

        bands = frequencies.enumerated().map {
            Band(id: $0.offset, frequency: $0.element, gain: 0)
        }

        engine = AVAudioEngine()
        playerNode = AVAudioPlayerNode()
        equalizer = AVAudioUnitEQ(numberOfBands: 10)

        configureEqualizer()
        configureGraph()
        applyGains(for: selectedPreset)
    }

     func applyGains(for preset: Preset) {
        guard let gains = presetGains[preset] else { return }
        for (index, gain) in gains.enumerated() {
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
        engine.attach(equalizer)
        do {
            try connect(playerNode, to: equalizer)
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

            playbackGeneration += 1
            let generation = playbackGeneration

            playerNode.scheduleSegment(
                audioFile,
                startingFrame: startFrame,
                frameCount: AVAudioFrameCount(remainingFrames),
                at: nil,
                completionCallbackType: .dataPlayedBack
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.playbackGeneration == generation else { return }
                    self.handlePlaybackFinished()
                }
            }

            scheduledFile = true
        }

        playbackStartedAt = .now
        try playerNode.playAudio()
    }
    
    func seek(to time: TimeInterval) {
        guard let audioFile else { return }

        let wasPlaying = isPlaying
        let newTime = min(max(time, 0), duration)

        playbackGeneration += 1
        let generation = playbackGeneration

        playerNode.stop()
        scheduledFile = false
        playbackStartedAt = nil
        position = newTime

        guard wasPlaying else { return }

        let sampleRate = audioFile.processingFormat.sampleRate
        let startFrame = AVAudioFramePosition(newTime * sampleRate)
        let remainingFrames = audioFile.length - startFrame

        guard remainingFrames > 0 else {
            handlePlaybackFinished()
            return
        }

        playerNode.scheduleSegment(
            audioFile,
            startingFrame: startFrame,
            frameCount: AVAudioFrameCount(remainingFrames),
            at: nil,
            completionCallbackType: .dataPlayedBack
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.playbackGeneration == generation else { return }
                self.handlePlaybackFinished()
            }
        }

        scheduledFile = true
        playbackStartedAt = .now

        do {
            try playerNode.playAudio()
        } catch {
            print("Seek playback error:", error)
        }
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

    func setGain1(_ gain: Float, at index: Int) {
        guard bands.indices.contains(index) else { return }
        bands[index].gain = gain
        equalizer.bands[index].gain = gain
        presetGains[selectedPreset]?[index] = gain
    }
    
    func setGain(_ gain: Float, at index: Int) {
        guard bands.indices.contains(index) else { return }

        bands[index].gain = gain
        equalizer.bands[index].gain = gain
        presetGains[selectedPreset]?[index] = gain

        if selectedPreset == .custom {
            saveCustomGains()
        }
    }
    
    func apply(_ preset: Preset) {
        selectedPreset = preset

        guard let gains = presetGains[preset] else { return }

        for (index, gain) in gains.enumerated() {
            guard bands.indices.contains(index) else { continue }

            bands[index].gain = gain
            equalizer.bands[index].gain = gain
        }
    }

    func apply1(_ preset: Preset) {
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
        onPlaybackFinished?()
    }

    private func configureAudioSession1() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
        } catch {
            print("Audio session error:", error)
        }
    }
    
    private func configureAudioSession() {
        guard !audioSessionConfigured else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback)
            audioSessionConfigured = true
        } catch {
            print("Audio session error:", error)
        }
    }
    
    private func saveCustomGains() {
        guard let data = try? JSONEncoder().encode(presetGains[.custom]) else { return }
        defaults.set(data, forKey: "customEQGains")
    }

    private func loadCustomGains() -> [Float] {
        guard let data = defaults.data(forKey: "customEQGains"),
              let gains = try? JSONDecoder().decode([Float].self, from: data),
              gains.count == frequencies.count else {
            return Preset.custom.gains
        }
        return gains
    }
}

//
//  VoiceSearch.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/10/03.
//
import AVFoundation
import Observation
import Speech


@MainActor
@Observable
final class VoiceSearch {
    
    private(set) var isListening = false
    private(set) var error: Error?
    private var audioEngine: AVAudioEngine?
    private var analyzer: SpeechAnalyzer?
    private var transcriber: SpeechTranscriber?
    private var inputBuilder: AsyncStream<AnalyzerInput>.Continuation?
    private var converter: AnalyzerInputConverter?
    private var resultsTask: Task<Void, Never>?
    private var startTask: Task<Void, Never>?
    private var finalizedText = ""
    private var volatileText = ""

    func start() {
        guard !isListening else { return }
        error = nil
        finalizedText = ""
        volatileText = ""
        isListening = true

        startTask = Task {
            do {
                try await startRecognition()
            } catch {
                self.error = error
                self.isListening = false
                cleanup()
            }
        }
    }

    func stop() async -> String {
        guard isListening else {
            return currentText
        }

        isListening = false
        startTask?.cancel()

        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)

        guard let inputBuilder else {
            cleanup()
            return currentText
        }

        if let converter {
            do {
                let inputs = try converter.flush()
                for input in inputs {
                    inputBuilder.yield(input)
                }
            } catch {
                self.error = error
            }
        }

        inputBuilder.finish()
        self.inputBuilder = nil

        do {
            try await analyzer?.finalizeAndFinishThroughEndOfInput()
        } catch {
            self.error = error
        }

        await resultsTask?.value

        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )

        let text = currentText
        cleanup()
        return text
    }

    private func startRecognition() async throws {
        guard !Task.isCancelled else { return }

        guard await AVAudioApplication.requestRecordPermission() else {
            throw VoiceSearchError.microphonePermissionDenied
        }

        guard !Task.isCancelled else { return }

         let locale = Locale.current
      //  let locale = Locale(identifier: "en-US")

        guard let supportedLocale = await SpeechTranscriber.supportedLocale(
            equivalentTo: locale
        ) else {
            throw VoiceSearchError.unsupportedLocale
        }
        
        print("Voice search locale:", supportedLocale.identifier)

        guard SpeechTranscriber.isAvailable else {
            throw VoiceSearchError.speechUnavailable
        }

        let transcriber = SpeechTranscriber(
            locale: supportedLocale,
            preset: .progressiveTranscription
        )
        self.transcriber = transcriber

        if let installationRequest = try await AssetInventory.assetInstallationRequest(
            supporting: [transcriber]
        ) {
            try await installationRequest.downloadAndInstall()
        }

        guard !Task.isCancelled else { return }

        guard let analyzerFormat = await SpeechAnalyzer.bestAvailableAudioFormat(
            compatibleWith: [transcriber]
        ) else {
            throw VoiceSearchError.noAudioFormat
        }

        let analyzer = SpeechAnalyzer(modules: [transcriber])
        self.analyzer = analyzer

        let (inputSequence, inputBuilder) = AsyncStream<AnalyzerInput>.makeStream()
        self.inputBuilder = inputBuilder

        let converter = AnalyzerInputConverter(analyzerFormat: analyzerFormat)
        self.converter = converter

        resultsTask = Task { [weak self] in
            do {
                for try await result in transcriber.results {
                    let text = String(result.text.characters)

                    guard let self else { return }

                    if result.isFinal {
                        if !text.isEmpty {
                            if !self.finalizedText.isEmpty {
                                self.finalizedText += " "
                            }
                            self.finalizedText += text
                        }
                        self.volatileText = ""
                    } else {
                        self.volatileText = text
                    }
                }
            } catch {
                self?.error = error
            }
        }

        try await analyzer.start(inputSequence: inputSequence)

        guard !Task.isCancelled, isListening else { return }

        let audioSession = AVAudioSession.sharedInstance()
  //      try audioSession.setCategory(.record, mode: .spokenAudio)
        
        try audioSession.setCategory(
            .playAndRecord,
            mode: .spokenAudio,
            options: [.defaultToSpeaker, .allowBluetoothHFP]
        )

        try audioSession.setActive(
            true,
            options: .notifyOthersOnDeactivation
        )

        let engine = AVAudioEngine()
        audioEngine = engine

        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(
            onBus: 0,
            bufferSize: 4096,
            format: inputFormat
        ) { [weak self] buffer, time in
            guard let self else { return }

            Task { @MainActor in
                guard self.isListening else { return }
                guard let converter = self.converter else { return }

                do {
                    let inputs = try converter.convert(buffer, at: time)
                    for input in inputs {
                        self.inputBuilder?.yield(input)
                    }
                } catch {
                    self.error = error
                }
            }
        }

        engine.prepare()
        try engine.start()
    }

    private var currentText: String {
        let text = finalizedText + (finalizedText.isEmpty ? "" : " ") + volatileText
        return text.trim().trimmingCharacters(in: .punctuationCharacters)
    }

    private func cleanup() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil
        analyzer = nil
        transcriber = nil
        inputBuilder = nil
        converter = nil
        resultsTask = nil
        startTask = nil
    }
}

enum VoiceSearchError: Error {
    case microphonePermissionDenied
    case unsupportedLocale
    case speechUnavailable
    case noAudioFormat
}

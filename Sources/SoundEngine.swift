import AVFoundation
import Foundation

final class SoundEngine {
    static let shared = SoundEngine()

    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private let sampleRate: Double = 44100
    private var isAvailable = false

    private init() {
        setupAudio()
    }

    private func setupAudio() {
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        engine.attach(player)

        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.25

        do {
            try engine.start()
            player.play()
            self.engine = engine
            self.playerNode = player
            self.isAvailable = true
        } catch {
            self.isAvailable = false
        }
    }

    private func playToneSequence(_ notes: [(freq: Double, duration: Double, wave: Int)], volume: Float = 0.35) {
        guard isAvailable, let player = playerNode, let engine = engine else { return }
        if !engine.isRunning {
            try? engine.start()
            player.play()
        }

        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let totalSamples = notes.reduce(0) { $0 + Int($1.duration * sampleRate) }
        guard totalSamples > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalSamples)) else { return }
        buffer.frameLength = AVAudioFrameCount(totalSamples)

        guard let channelData = buffer.floatChannelData?[0] else { return }

        var offset = 0
        for note in notes {
            let count = Int(note.duration * sampleRate)
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let progress = Double(i) / Double(max(count, 1))
                let env = Float(1.0 - progress * 0.7)
                var sample: Float = 0

                if note.freq > 0 {
                    let phase = (t * note.freq).truncatingRemainder(dividingBy: 1.0)
                    switch note.wave {
                    case 0: // Square
                        sample = phase < 0.5 ? 1.0 : -1.0
                    case 1: // Triangle
                        sample = Float(4.0 * abs(phase - 0.5) - 1.0)
                    default: // Noise
                        sample = Float.random(in: -1.0...1.0)
                    }
                }
                channelData[offset + i] = sample * volume * env
            }
            offset += count
        }

        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
    }

    func playJump() {
        playToneSequence([
            (260, 0.04, 0),
            (380, 0.04, 0),
            (520, 0.06, 0)
        ], volume: 0.25)
    }

    func playCoin() {
        playToneSequence([
            (987.77, 0.06, 0),
            (1318.51, 0.16, 0)
        ], volume: 0.25)
    }

    func playStomp() {
        playToneSequence([
            (400, 0.04, 1),
            (220, 0.05, 1),
            (120, 0.06, 2)
        ], volume: 0.3)
    }

    func playPowerUp() {
        playToneSequence([
            (523.25, 0.06, 0),
            (659.25, 0.06, 0),
            (783.99, 0.06, 0),
            (1046.50, 0.12, 0)
        ], volume: 0.28)
    }

    func playBump() {
        playToneSequence([
            (160, 0.05, 1),
            (110, 0.05, 1)
        ], volume: 0.25)
    }

    func playHurt() {
        playToneSequence([
            (300, 0.08, 0),
            (220, 0.08, 0),
            (150, 0.14, 0)
        ], volume: 0.3)
    }

    func playLevelClear() {
        playToneSequence([
            (523.25, 0.09, 0),
            (659.25, 0.09, 0),
            (783.99, 0.09, 0),
            (1046.50, 0.14, 0),
            (783.99, 0.09, 0),
            (1046.50, 0.25, 0)
        ], volume: 0.28)
    }

    func playGameOver() {
        playToneSequence([
            (392.00, 0.15, 0),
            (349.23, 0.15, 0),
            (329.63, 0.15, 0),
            (261.63, 0.35, 0)
        ], volume: 0.3)
    }
}

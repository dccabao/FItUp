import AVFoundation
import os
import UserNotifications

enum SoundEffect: String {
    case task, badge, levelUp = "level-up", rankUp = "rank-up", step, finish, crit
}

/// Short effects that follow the silent switch and mix with music or a game that is already playing.
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()
    nonisolated static let settingKey = "soundEffects"

    private let logger = Logger(subsystem: "com.dccabao.fitup", category: "sounds")
    private var players: [SoundEffect: AVAudioPlayer] = [:]

    private init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            logger.error("Could not set the audio category: \(error.localizedDescription, privacy: .public)")
        }
    }

    func play(_ effect: SoundEffect, volume: Float = 1) {
        guard UserDefaults.standard.object(forKey: Self.settingKey) as? Bool ?? true,
              let player = player(for: effect) else { return }
        player.volume = volume
        player.currentTime = 0
        if !player.play() { logger.error("Could not play \(effect.rawValue, privacy: .public)") }
    }

    private func player(for effect: SoundEffect) -> AVAudioPlayer? {
        if let player = players[effect] { return player }
        guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            logger.error("Could not load \(effect.rawValue, privacy: .public)")
            return nil
        }
        players[effect] = player
        return player
    }
}

extension UNNotificationSound {
    static var reminder: UNNotificationSound { UNNotificationSound(named: UNNotificationSoundName("reminder.wav")) }
}

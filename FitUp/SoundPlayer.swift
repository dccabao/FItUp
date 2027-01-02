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
    nonisolated static let fightVolumeKey = "fightVolume"
    nonisolated static let fightVolumeDefault = 0.6
    /// More at once turns into noise.
    private static let fightVoices = 3

    private let logger = Logger(subsystem: "com.dccabao.fitup", category: "sounds")
    private var players: [String: AVAudioPlayer] = [:]
    var isFightPaused = false
    private var fightPlayers: [String: AVAudioPlayer] = [:]

    private init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            logger.error("Could not set the audio category: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Starts the audio system ahead of the first sound, away from the main thread, so the picture doesn't stutter.
    func prepare() async {
        guard isOn else { return }
        let problem = await Task.detached {
            do {
                try AVAudioSession.sharedInstance().setActive(true)
                return nil as String?
            } catch {
                return error.localizedDescription
            }
        }.value
        if let problem { logger.error("Could not start audio: \(problem, privacy: .public)") }
    }

    func play(_ effect: SoundEffect, volume: Float = 1) {
        guard isOn else { return }
        start(effect.rawValue, volume: volume, in: &players)
    }

    /// Sounds of the Hero tab, which have their own volume. `always` is for rare moments that must not be skipped.
    func playFight(_ name: String, volume: Float, always: Bool = false, overPause: Bool = false) {
        let setting = Float(UserDefaults.standard.object(forKey: Self.fightVolumeKey) as? Double ?? Self.fightVolumeDefault)
        guard isOn, overPause || !isFightPaused, setting > 0, always || fightPlayers.values.count(where: \.isPlaying) < Self.fightVoices else { return }
        start(name, volume: volume * setting, in: &fightPlayers)
    }

    private var isOn: Bool { UserDefaults.standard.object(forKey: Self.settingKey) as? Bool ?? true }

    private func start(_ name: String, volume: Float, in players: inout [String: AVAudioPlayer]) {
        guard let player = players[name] ?? load(name) else { return }
        players[name] = player
        player.volume = volume
        player.currentTime = 0
        if !player.play() { logger.error("Could not play \(name, privacy: .public)") }
    }

    private func load(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            logger.error("Could not load \(name, privacy: .public)")
            return nil
        }
        return player
    }
}

extension UNNotificationSound {
    static var reminder: UNNotificationSound { UNNotificationSound(named: UNNotificationSoundName("reminder.wav")) }
}

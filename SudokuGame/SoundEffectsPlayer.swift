import AVFoundation

enum SudokuSoundEffect: String, CaseIterable, Sendable {
    case buttonTap = "ButtonTap"
    case cellSelect = "CellSelect"
    case correctEntry = "CorrectEntry"
    case incorrectEntry = "IncorrectEntry"
    case hint = "Hint"
    case undo = "Undo"
    case erase = "Erase"
    case victory = "Victory"
    case gameOver = "GameOver"
}

@MainActor
final class SoundEffectsPlayer {
    private var players: [SudokuSoundEffect: AVAudioPlayer] = [:]

    func play(_ effect: SudokuSoundEffect, volume: Float) {
        guard let player = player(for: effect) else { return }
        player.currentTime = 0
        player.volume = min(1, max(0, volume))
        player.play()
    }

    func stopAll() {
        for player in players.values where player.isPlaying { player.stop() }
    }

    private func player(for effect: SudokuSoundEffect) -> AVAudioPlayer? {
        if let cached = players[effect] { return cached }
        let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav", subdirectory: "Resources/Audio")
            ?? Bundle.main.url(forResource: effect.rawValue, withExtension: "wav", subdirectory: "Audio")
            ?? Bundle.main.url(forResource: effect.rawValue, withExtension: "wav")
        guard let url, let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        players[effect] = player
        return player
    }
}

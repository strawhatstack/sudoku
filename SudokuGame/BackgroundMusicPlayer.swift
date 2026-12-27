import AVFoundation

@MainActor
final class BackgroundMusicPlayer {
    private var player: AVAudioPlayer?
    private let resourceName = "JapaneseGardenLoop"

    var isPlaying: Bool { player?.isPlaying ?? false }

    func prepare() {
        guard player == nil, let url = Self.resourceURL(name: resourceName) else { return }
        guard let prepared = try? AVAudioPlayer(contentsOf: url) else { return }
        prepared.numberOfLoops = -1
        prepared.volume = 0.35
        prepared.prepareToPlay()
        player = prepared
    }

    func play(volume: Float, restart: Bool = false) {
        prepare()
        guard let player else { return }
        player.volume = min(1, max(0, volume))
        if restart { player.currentTime = 0 }
        if !player.isPlaying { player.play() }
    }

    func pause() { player?.pause() }

    private static func resourceURL(name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Resources/Audio")
            ?? Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Audio")
            ?? Bundle.main.url(forResource: name, withExtension: "wav")
    }
}

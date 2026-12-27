import AVFoundation
import Combine
import Foundation

struct AudioPreferences: Codable, Equatable, Sendable {
    var musicEnabled = true
    var musicVolume: Double = 0.35
    var effectsEnabled = true
    var effectsVolume: Double = 0.60

    mutating func clampVolumes() {
        musicVolume = min(1, max(0, musicVolume))
        effectsVolume = min(1, max(0, effectsVolume))
    }
}

@MainActor
final class AudioManager: ObservableObject {
    static let shared = AudioManager()

    @Published private(set) var preferences: AudioPreferences
    private let musicPlayer = BackgroundMusicPlayer()
    private let effectsPlayer = SoundEffectsPlayer()
    private let defaultsKey = "sudoku.audioPreferences.v1"
    private let session = AVAudioSession.sharedInstance()
    private var isForeground = true
    private var isInterrupted = false
    private var wasPlayingBeforeInterruption = false
    private var pausedForRouteChange = false
    private var musicPreviewTask: Task<Void, Never>?
    private var isPreviewingMusic = false
    private var observers: [NSObjectProtocol] = []

    private init() {
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let saved = try? JSONDecoder().decode(AudioPreferences.self, from: data) {
            preferences = saved
        } else {
            preferences = AudioPreferences()
        }
        preferences.clampVolumes()
        configureSession()
        musicPlayer.prepare()
        installSessionObservers()
        reconcileMusicPlayback()
    }

    func setMusicEnabled(_ enabled: Bool) {
        var updated = preferences
        updated.musicEnabled = enabled
        preferences = updated
        if enabled { pausedForRouteChange = false }
        else {
            isPreviewingMusic = false
            musicPreviewTask?.cancel()
        }
        persist()
        reconcileMusicPlayback()
    }

    func setMusicVolume(_ volume: Double) {
        var updated = preferences
        updated.musicVolume = volume
        preferences = updated
        persist()
        if musicPlayer.isPlaying { musicPlayer.play(volume: Float(updated.musicVolume)) }
    }

    func setEffectsEnabled(_ enabled: Bool) {
        var updated = preferences
        updated.effectsEnabled = enabled
        preferences = updated
        persist()
        if !enabled { effectsPlayer.stopAll() }
    }

    func setEffectsVolume(_ volume: Double) {
        var updated = preferences
        updated.effectsVolume = volume
        preferences = updated
        persist()
    }

    func setForeground(_ foreground: Bool) {
        guard isForeground != foreground else { return }
        isForeground = foreground
        if foreground { reconcileMusicPlayback() }
        else {
            musicPlayer.pause()
            effectsPlayer.stopAll()
        }
    }

    func play(_ effect: SudokuSoundEffect) {
        guard isForeground, !isInterrupted, preferences.effectsEnabled else { return }
        effectsPlayer.play(effect, volume: Float(preferences.effectsVolume))
    }

    func previewMusic() {
        guard isForeground, !isInterrupted else { return }
        isPreviewingMusic = !preferences.musicEnabled
        pausedForRouteChange = false
        musicPlayer.play(volume: Float(preferences.musicVolume), restart: true)
        musicPreviewTask?.cancel()
        musicPreviewTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 12_000_000_000)
            guard let self else { return }
            self.isPreviewingMusic = false
            if !self.preferences.musicEnabled { self.musicPlayer.pause() }
        }
    }

    func previewEffects() {
        guard isForeground, !isInterrupted else { return }
        let volume = Float(preferences.effectsVolume)
        effectsPlayer.play(.buttonTap, volume: volume)
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 360_000_000)
            guard let self, self.isForeground, !self.isInterrupted else { return }
            self.effectsPlayer.play(.correctEntry, volume: volume)
        }
    }

    private func configureSession() {
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Playback remains graceful when the OS cannot activate this session.
        }
    }

    private func reconcileMusicPlayback() {
        guard isForeground, !isInterrupted, !pausedForRouteChange,
              preferences.musicEnabled || isPreviewingMusic else {
            musicPlayer.pause()
            return
        }
        do { try session.setActive(true) } catch { return }
        musicPlayer.play(volume: Float(preferences.musicVolume))
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(preferences) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    private func installSessionObservers() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let options = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt
            Task { @MainActor [weak self] in self?.handleInterruption(rawType: type, rawOptions: options) }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: session, queue: .main) { [weak self] note in
            let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            Task { @MainActor [weak self] in self?.handleRouteChange(rawReason: reason) }
        })
    }

    private func handleInterruption(rawType: UInt?, rawOptions: UInt?) {
        guard let rawType,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
        switch type {
        case .began:
            wasPlayingBeforeInterruption = musicPlayer.isPlaying
            isInterrupted = true
            musicPlayer.pause()
            effectsPlayer.stopAll()
        case .ended:
            let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions ?? 0)
            isInterrupted = false
            if options.contains(.shouldResume) || wasPlayingBeforeInterruption {
                do { try session.setActive(true) } catch { return }
                reconcileMusicPlayback()
            }
            wasPlayingBeforeInterruption = false
        @unknown default:
            isInterrupted = false
            reconcileMusicPlayback()
        }
    }

    private func handleRouteChange(rawReason: UInt?) {
        guard let rawReason,
              let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason) else { return }
        if reason == .oldDeviceUnavailable {
            pausedForRouteChange = true
            musicPlayer.pause()
        } else if reason == .newDeviceAvailable, hasPrivateListeningRoute {
            pausedForRouteChange = false
            reconcileMusicPlayback()
        }
    }

    private var hasPrivateListeningRoute: Bool {
        session.currentRoute.outputs.contains { output in
            switch output.portType {
            case .headphones, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .airPlay: true
            default: false
            }
        }
    }
}

import SwiftUI

struct AudioSettingsSection: View {
    @ObservedObject private var audio = AudioManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            HStack(spacing: 10) {
                Image(systemName: "waveform")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(SudokuPalette.blue)
                Text("Sound & music")
                    .font(.system(size: 22, weight: .semibold, design: .serif))
                    .foregroundStyle(SudokuPalette.navy)
            }

            Toggle(isOn: Binding(get: { audio.preferences.musicEnabled }, set: audio.setMusicEnabled)) {
                Label("Background music", systemImage: "music.note")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(SudokuPalette.ink)
            }
            .tint(SudokuPalette.navy)

            volumeControl(title: "Music volume", value: audio.preferences.musicVolume,
                          enabled: audio.preferences.musicEnabled, icon: "speaker.wave.2.fill",
                          update: audio.setMusicVolume)

            Divider().overlay(SudokuPalette.line.opacity(0.6))

            Toggle(isOn: Binding(get: { audio.preferences.effectsEnabled }, set: audio.setEffectsEnabled)) {
                Label("Sound effects", systemImage: "sparkle")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(SudokuPalette.ink)
            }
            .tint(SudokuPalette.navy)

            volumeControl(title: "Effects volume", value: audio.preferences.effectsVolume,
                          enabled: audio.preferences.effectsEnabled, icon: "speaker.wave.2",
                          update: audio.setEffectsVolume)

            HStack(spacing: 10) {
                SecondaryActionButton(title: "Preview Music", systemImage: "play.fill") { audio.previewMusic() }
                SecondaryActionButton(title: "Preview Effects", systemImage: "bell") { audio.previewEffects() }
            }
            .frame(maxWidth: .infinity)
            Text("Your sound preferences are saved on this iPad.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(SudokuPalette.muted)
        }
        .padding(22)
        .frame(maxWidth: 560, alignment: .leading)
        .background(SudokuPalette.paper.opacity(0.95), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SudokuPalette.line, lineWidth: 1))
    }

    private func volumeControl(title: String, value: Double, enabled: Bool, icon: String,
                               update: @escaping (Double) -> Void) -> some View {
        VStack(spacing: 4) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(SudokuPalette.muted)
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(SudokuPalette.navy)
            }
            Slider(value: Binding(get: { value }, set: update), in: 0...1, step: 0.01)
                .tint(SudokuPalette.blue)
                .disabled(!enabled)
                .accessibilityLabel(title)
        }
        .opacity(enabled ? 1 : 0.55)
    }
}

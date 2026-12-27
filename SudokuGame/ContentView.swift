import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = SudokuGameViewModel()
    @StateObject private var audioManager = AudioManager.shared

    var body: some View {
        ZStack {
            switch model.screen {
            case .home:
                HomeView(model: model)
            case .difficulty:
                DifficultySelectionView(model: model)
            case .game:
                SudokuGameView(model: model)
            case .victory:
                VictoryView(model: model)
            case .gameOver:
                GameOverView(model: model)
            case .statistics:
                StatisticsView(model: model)
            case .settings:
                SettingsView(model: model)
            }
        }
        .background(SudokuPalette.cream)
        .preferredColorScheme(.light)
        .animation(.easeInOut(duration: 0.2), value: model.screen)
        .onChange(of: scenePhase) { _, phase in
            model.setSceneActive(phase == .active)
            audioManager.setForeground(phase == .active)
        }
    }
}


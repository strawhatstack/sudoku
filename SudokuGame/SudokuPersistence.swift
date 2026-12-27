import Foundation

@MainActor
enum SudokuPersistence {
    private static let defaults = UserDefaults.standard
    private static let activeKey = "sudoku.activeGame.v1"
    private static let statsKey = "sudoku.statistics.v1"

    static func loadGame() -> SudokuGameState? {
        guard let data = defaults.data(forKey: activeKey) else { return nil }
        return try? JSONDecoder().decode(SudokuGameState.self, from: data)
    }

    static func saveGame(_ game: SudokuGameState?) {
        guard let game, let data = try? JSONEncoder().encode(game) else {
            defaults.removeObject(forKey: activeKey)
            return
        }
        defaults.set(data, forKey: activeKey)
    }

    static func loadStatistics() -> SudokuStatistics {
        guard let data = defaults.data(forKey: statsKey),
              let stats = try? JSONDecoder().decode(SudokuStatistics.self, from: data) else {
            return SudokuStatistics()
        }
        return stats
    }

    static func saveStatistics(_ statistics: SudokuStatistics) {
        guard let data = try? JSONEncoder().encode(statistics) else { return }
        defaults.set(data, forKey: statsKey)
    }
}

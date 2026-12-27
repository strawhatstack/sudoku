import Foundation
import SwiftUI
import Combine

@MainActor
final class SudokuGameViewModel: ObservableObject {
    @Published var screen: SudokuScreen = .home
    @Published var game: SudokuGameState?
    @Published var statistics: SudokuStatistics
    @Published var selectedDifficulty: SudokuDifficulty = .medium
    @Published var isGenerating = false
    @Published var notesMode = false
    @Published var showLeaveConfirmation = false
    @Published var showReplaceConfirmation = false
    @Published var showResetConfirmation = false
    @Published var result: SudokuGameSummary?
    @Published var resultPuzzle: SudokuPuzzle?
    @Published var isNewBestTime = false
    @Published var celebrationVisible = false
    private var sceneIsActive = true

    init() {
        game = SudokuPersistence.loadGame()
        statistics = SudokuPersistence.loadStatistics()
        if let game { selectedDifficulty = game.puzzle.difficulty }
    }

    var hasSavedGame: Bool { game != nil }
    var formattedTime: String { Self.formatTime(game?.elapsedSeconds ?? 0) }
    var conflictingIndices: Set<Int> {
        guard let game else { return [] }
        var result: Set<Int> = []
        for index in 0..<81 where game.values[index] != 0 {
            if SudokuValidator.hasConflict(game.values, at: index) { result.insert(index) }
        }
        return result
    }

    func countRemaining(_ digit: Int) -> Int {
        guard let game else { return 9 }
        return max(0, 9 - game.values.filter { $0 == digit }.count)
    }

    func requestNewGame() {
        if game != nil { showReplaceConfirmation = true }
        else { screen = .difficulty }
    }

    func confirmReplaceGame() { showReplaceConfirmation = false; screen = .difficulty }
    func cancelReplaceGame() { showReplaceConfirmation = false }

    func startSelectedDifficulty() {
        guard !isGenerating else { return }
        isGenerating = true
        let difficulty = selectedDifficulty
        Task { [weak self] in
            let puzzle = await Task.detached(priority: .userInitiated) {
                SudokuGenerator.generate(difficulty: difficulty)
            }.value
            guard let self else { return }
            let newGame = SudokuGameState(puzzle: puzzle)
            self.game = newGame
            self.result = nil
            self.celebrationVisible = false
            self.notesMode = false
            self.isGenerating = false
            self.screen = .game
            SudokuPersistence.saveGame(newGame)
        }
    }

    func continueGame() {
        guard var game else { return }
        game.isPaused = false
        self.game = game
        screen = .game
        save()
    }

    func requestHomeFromGame() { showLeaveConfirmation = true }

    func leaveGameForHome() {
        guard var game else { screen = .home; return }
        game.isPaused = true
        self.game = game
        showLeaveConfirmation = false
        screen = .home
        save()
    }

    func cancelLeaveGame() { showLeaveConfirmation = false }

    func setSceneActive(_ active: Bool) { sceneIsActive = active }

    func tick() {
        guard sceneIsActive, screen == .game, var game, !game.isPaused else { return }
        game.elapsedSeconds += 1
        self.game = game
        save()
    }

    func togglePause() {
        guard var game else { return }
        game.isPaused.toggle()
        self.game = game
        save()
    }

    func selectCell(_ index: Int) {
        guard (0..<81).contains(index), var game else { return }
        guard game.selectedIndex != index else { return }
        game.selectedIndex = index
        self.game = game
        AudioManager.shared.play(.cellSelect)
        save()
    }

    func toggleNotesMode() {
        notesMode.toggle()
        AudioManager.shared.play(.buttonTap)
    }

    func enter(_ digit: Int) {
        guard (1...9).contains(digit), var game, !game.isPaused,
              let index = game.selectedIndex, !game.isGiven(index) else { return }
        if notesMode {
            guard game.values[index] == 0 else { return }
            pushUndoSnapshot(&game)
            if game.notes[index].contains(digit) { game.notes[index].remove(digit) }
            else { game.notes[index].insert(digit) }
            self.game = game
            AudioManager.shared.play(.buttonTap)
            save()
            return
        }
        guard game.values[index] != digit else { return }
        pushUndoSnapshot(&game)
        game.values[index] = digit
        game.notes[index].removeAll()
        if digit != game.puzzle.solution[index] {
            game.mistakes += 1
            AudioManager.shared.play(.incorrectEntry)
        } else {
            AudioManager.shared.play(.correctEntry)
        }
        let didLose = game.mistakes >= 3
        let didWin = game.values == game.puzzle.solution
        self.game = game
        if didLose { finish(won: false) }
        else if didWin { finish(won: true) }
        else { save() }
    }

    func eraseSelectedCell() {
        guard var game, let index = game.selectedIndex, !game.isGiven(index), !game.isPaused else { return }
        guard game.values[index] != 0 || !game.notes[index].isEmpty else { return }
        pushUndoSnapshot(&game)
        game.values[index] = 0
        game.notes[index].removeAll()
        self.game = game
        AudioManager.shared.play(.erase)
        save()
    }

    func clearSelectedNotes() {
        guard var game, let index = game.selectedIndex, !game.notes[index].isEmpty else { return }
        pushUndoSnapshot(&game)
        game.notes[index].removeAll()
        self.game = game
        AudioManager.shared.play(.erase)
        save()
    }

    func undo() {
        guard var game, let previous = game.undoStack.popLast() else { return }
        game.values = previous.values
        game.notes = previous.notes
        game.selectedIndex = previous.selectedIndex
        self.game = game
        AudioManager.shared.play(.undo)
        save()
    }

    func useHint() {
        guard var game, game.remainingHints > 0, !game.isPaused else { return }
        let index: Int
        if let selected = game.selectedIndex, game.values[selected] == 0 { index = selected }
        else if let empty = game.values.firstIndex(of: 0) { index = empty }
        else { return }
        pushUndoSnapshot(&game)
        game.values[index] = game.puzzle.solution[index]
        game.notes[index].removeAll()
        game.selectedIndex = index
        game.hintsUsed += 1
        let didWin = game.values == game.puzzle.solution
        self.game = game
        AudioManager.shared.play(.hint)
        if didWin { finish(won: true) } else { save() }
    }

    func resetStatistics() {
        statistics = SudokuStatistics()
        SudokuPersistence.saveStatistics(statistics)
        showResetConfirmation = false
    }

    func playAgain() {
        if let result { selectedDifficulty = result.difficulty }
        screen = .difficulty
    }

    func backToHome() { screen = .home }

    func finish(won: Bool) {
        guard let game else { return }
        let summary = SudokuGameSummary(
            difficulty: game.puzzle.difficulty,
            duration: game.elapsedSeconds,
            hintsUsed: game.hintsUsed,
            mistakes: game.mistakes,
            won: won
        )
        let previousBest = statistics.bestTime(for: game.puzzle.difficulty)
        isNewBestTime = won && (previousBest == nil || game.elapsedSeconds < (previousBest ?? Int.max))
        celebrationVisible = won
        resultPuzzle = game.puzzle
        AudioManager.shared.play(won ? .victory : .gameOver)
        statistics.record(summary)
        SudokuPersistence.saveStatistics(statistics)
        result = summary
        self.game = nil
        SudokuPersistence.saveGame(nil)
        screen = won ? .victory : .gameOver
    }

    private func pushUndoSnapshot(_ game: inout SudokuGameState) {
        game.undoStack.append(SudokuSnapshot(values: game.values, notes: game.notes, selectedIndex: game.selectedIndex))
        if game.undoStack.count > 100 { game.undoStack.removeFirst() }
    }

    private func save() {
        if let game { SudokuPersistence.saveGame(game) }
    }

    static func formatTime(_ seconds: Int) -> String {
        let minutes = max(0, seconds) / 60
        let remaining = max(0, seconds) % 60
        return String(format: "%02d:%02d", minutes, remaining)
    }
}

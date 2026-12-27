import Foundation

enum SudokuDifficulty: String, CaseIterable, Codable, Identifiable, Sendable {
    case easy, medium, hard, expert

    nonisolated var id: String { rawValue }
    nonisolated var title: String { rawValue.capitalized }
    nonisolated var subtitle: String {
        switch self {
        case .easy: "A gentle warm-up"
        case .medium: "A steady challenge"
        case .hard: "For a practiced eye"
        case .expert: "Take your time"
        }
    }
    nonisolated var emptyRange: ClosedRange<Int> {
        switch self {
        case .easy: 35...40
        case .medium: 41...48
        case .hard: 49...54
        case .expert: 55...60
        }
    }
    nonisolated var targetEffort: Int {
        switch self {
        case .easy: 170
        case .medium: 260
        case .hard: 370
        case .expert: 500
        }
    }
}

struct SudokuPuzzle: Codable, Sendable {
    let clues: [Int]
    let solution: [Int]
    let difficulty: SudokuDifficulty
    let rating: Int

    nonisolated init(clues: [Int], solution: [Int], difficulty: SudokuDifficulty, rating: Int) {
        self.clues = clues
        self.solution = solution
        self.difficulty = difficulty
        self.rating = rating
    }
}

struct SudokuSnapshot: Codable, Sendable {
    var values: [Int]
    var notes: [Set<Int>]
    var selectedIndex: Int?
}

struct SudokuGameState: Codable, Sendable {
    var puzzle: SudokuPuzzle
    var values: [Int]
    var notes: [Set<Int>]
    var selectedIndex: Int?
    var elapsedSeconds: Int = 0
    var hintsUsed: Int = 0
    var mistakes: Int = 0
    var isPaused: Bool = false
    var undoStack: [SudokuSnapshot] = []

    init(puzzle: SudokuPuzzle) {
        self.puzzle = puzzle
        self.values = puzzle.clues
        self.notes = Array(repeating: [], count: 81)
        self.selectedIndex = nil
    }

    var remainingHints: Int { max(0, 3 - hintsUsed) }
    var isComplete: Bool { values == puzzle.solution }
    func isGiven(_ index: Int) -> Bool { puzzle.clues[index] != 0 }
}

struct SudokuGameSummary: Codable, Identifiable, Sendable {
    var id: UUID = UUID()
    var difficulty: SudokuDifficulty
    var duration: Int
    var hintsUsed: Int
    var mistakes: Int
    var won: Bool
    var date: Date = Date()
}

struct SudokuStatistics: Codable, Sendable {
    var gamesPlayed: Int = 0
    var wins: Int = 0
    var losses: Int = 0
    var totalPlaySeconds: Int = 0
    var bestTimes: [String: Int] = [:]
    var recentResults: [SudokuGameSummary] = []

    var winRate: Double { gamesPlayed == 0 ? 0 : Double(wins) / Double(gamesPlayed) }
    func bestTime(for difficulty: SudokuDifficulty) -> Int? { bestTimes[difficulty.rawValue] }

    mutating func record(_ summary: SudokuGameSummary) {
        gamesPlayed += 1
        totalPlaySeconds += summary.duration
        if summary.won {
            wins += 1
            if let best = bestTimes[summary.difficulty.rawValue] {
                if summary.duration < best { bestTimes[summary.difficulty.rawValue] = summary.duration }
            } else {
                bestTimes[summary.difficulty.rawValue] = summary.duration
            }
        } else {
            losses += 1
        }
        recentResults.insert(summary, at: 0)
        recentResults = Array(recentResults.prefix(12))
    }
}

enum SudokuScreen: Equatable {
    case home, difficulty, game, victory, gameOver, statistics, settings
}

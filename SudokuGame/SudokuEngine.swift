import Foundation

enum SudokuValidator {
    nonisolated static func candidates(in grid: [Int], at index: Int) -> Int {
        guard grid.count == 81, (0..<81).contains(index) else { return 0 }
        let row = index / 9
        let column = index % 9
        var used = 0
        for offset in 0..<9 {
            let rowValue = grid[row * 9 + offset]
            let columnValue = grid[offset * 9 + column]
            if rowValue > 0 { used |= 1 << rowValue }
            if columnValue > 0 { used |= 1 << columnValue }
        }
        let startRow = (row / 3) * 3
        let startColumn = (column / 3) * 3
        for r in startRow..<(startRow + 3) {
            for c in startColumn..<(startColumn + 3) {
                let value = grid[r * 9 + c]
                if value > 0 { used |= 1 << value }
            }
        }
        return 0x3FE & ~used
    }

    nonisolated static func isValid(_ grid: [Int], index: Int, value: Int) -> Bool {
        guard (1...9).contains(value), grid.count == 81, (0..<81).contains(index) else { return false }
        var copy = grid
        copy[index] = 0
        return candidates(in: copy, at: index) & (1 << value) != 0
    }

    nonisolated static func hasConflict(_ grid: [Int], at index: Int) -> Bool {
        guard grid.count == 81, (0..<81).contains(index), grid[index] != 0 else { return false }
        let value = grid[index]
        let row = index / 9
        let column = index % 9
        for offset in 0..<9 where offset != column {
            if grid[row * 9 + offset] == value { return true }
        }
        for offset in 0..<9 where offset != row {
            if grid[offset * 9 + column] == value { return true }
        }
        let startRow = (row / 3) * 3
        let startColumn = (column / 3) * 3
        for r in startRow..<(startRow + 3) {
            for c in startColumn..<(startColumn + 3) where r != row || c != column {
                if grid[r * 9 + c] == value { return true }
            }
        }
        return false
    }
}

enum SudokuSolver {
    nonisolated static func countSolutions(_ grid: [Int], limit: Int = 2) -> Int {
        guard grid.count == 81 else { return 0 }
        var board = grid
        var total = 0

        func search() {
            if total >= limit { return }
            var bestIndex: Int?
            var bestMask = 0
            var bestCount = 10
            for index in 0..<81 where board[index] == 0 {
                let mask = SudokuValidator.candidates(in: board, at: index)
                let count = mask.nonzeroBitCount
                if count == 0 { return }
                if count < bestCount {
                    bestIndex = index
                    bestMask = mask
                    bestCount = count
                    if count == 1 { break }
                }
            }
            guard let index = bestIndex else { total += 1; return }
            for value in 1...9 where bestMask & (1 << value) != 0 {
                board[index] = value
                search()
                board[index] = 0
                if total >= limit { return }
            }
        }

        search()
        return total
    }

    nonisolated static func makeCompletedGrid() -> [Int] {
        var board = Array(repeating: 0, count: 81)
        func fill() -> Bool {
            var bestIndex: Int?
            var bestMask = 0
            var bestCount = 10
            for index in 0..<81 where board[index] == 0 {
                let mask = SudokuValidator.candidates(in: board, at: index)
                let count = mask.nonzeroBitCount
                if count < bestCount {
                    bestIndex = index
                    bestMask = mask
                    bestCount = count
                    if count == 1 { break }
                }
            }
            guard let index = bestIndex else { return true }
            guard bestCount > 0 else { return false }
            var choices = (1...9).filter { bestMask & (1 << $0) != 0 }
            choices.shuffle()
            for value in choices {
                board[index] = value
                if fill() { return true }
                board[index] = 0
            }
            return false
        }
        _ = fill()
        return board
    }

    nonisolated static func searchEffort(_ grid: [Int]) -> (nodes: Int, depth: Int) {
        var board = grid
        var nodes = 0
        var maximumDepth = 0
        func search(_ depth: Int) -> Bool {
            nodes += 1
            maximumDepth = max(maximumDepth, depth)
            var bestIndex: Int?
            var bestMask = 0
            var bestCount = 10
            for index in 0..<81 where board[index] == 0 {
                let mask = SudokuValidator.candidates(in: board, at: index)
                let count = mask.nonzeroBitCount
                if count == 0 { return false }
                if count < bestCount {
                    bestIndex = index
                    bestMask = mask
                    bestCount = count
                    if count == 1 { break }
                }
            }
            guard let index = bestIndex else { return true }
            for value in 1...9 where bestMask & (1 << value) != 0 {
                board[index] = value
                if search(depth + 1) { board[index] = 0; return true }
                board[index] = 0
            }
            return false
        }
        _ = search(0)
        return (nodes, maximumDepth)
    }
}

struct SudokuRating: Sendable {
    let score: Int
    let nakedSingles: Int
    let hiddenSingles: Int
    let candidateTechniques: Int
    let searchNodes: Int
}

enum SudokuDifficultyRater {
    nonisolated private static func units() -> [[Int]] {
        var result: [[Int]] = []
        for row in 0..<9 { result.append((0..<9).map { row * 9 + $0 }) }
        for column in 0..<9 { result.append((0..<9).map { $0 * 9 + column }) }
        for boxRow in 0..<3 {
            for boxColumn in 0..<3 {
                var box: [Int] = []
                for r in 0..<3 { for c in 0..<3 { box.append((boxRow * 3 + r) * 9 + boxColumn * 3 + c) } }
                result.append(box)
            }
        }
        return result
    }

    nonisolated static func rate(_ clues: [Int]) -> SudokuRating {
        var grid = clues
        var excluded = Array(repeating: 0, count: 81)
        let allUnits = units()
        var naked = 0
        var hidden = 0
        var advanced = 0
        var score = 0

        func options(_ index: Int) -> Int {
            SudokuValidator.candidates(in: grid, at: index) & ~excluded[index]
        }
        func place(_ index: Int, _ value: Int, _ points: Int) {
            grid[index] = value
            naked += points == 1 ? 1 : 0
            hidden += points == 3 ? 1 : 0
            score += points
        }

        var madeProgress = true
        while grid.contains(0) && madeProgress {
            madeProgress = false
            for index in 0..<81 where grid[index] == 0 {
                let mask = options(index)
                if mask.nonzeroBitCount == 1 {
                    place(index, mask.trailingZeroBitCount, 1)
                    madeProgress = true
                    break
                }
            }
            if madeProgress { continue }

            for unit in allUnits {
                var found = false
                for value in 1...9 {
                    if unit.contains(where: { grid[$0] == value }) { continue }
                    let possible = unit.filter { grid[$0] == 0 && options($0) & (1 << value) != 0 }
                    if possible.count == 1 {
                        place(possible[0], value, 3)
                        madeProgress = true
                        found = true
                        break
                    }
                }
                if found { break }
            }
            if madeProgress { continue }

            // Naked pairs: two cells in one unit with the same two candidates reserve those values.
            var nakedPairApplied = false
            for unit in allUnits {
                let cells = unit.filter { grid[$0] == 0 }
                var pairApplied = false
                for first in 0..<cells.count {
                    let mask = options(cells[first])
                    guard mask.nonzeroBitCount == 2 else { continue }
                    let matches = cells.filter { options($0) == mask }
                    guard matches.count == 2 else { continue }
                    let priorEliminations = advanced
                    for other in cells where !matches.contains(other) {
                        let reduced = options(other) & mask
                        if reduced != 0 { excluded[other] |= mask; advanced += reduced.nonzeroBitCount; score += 8 * reduced.nonzeroBitCount }
                    }
                    if advanced > priorEliminations {
                        pairApplied = true
                        break
                    }
                }
                if pairApplied { nakedPairApplied = true; break }
            }
            if nakedPairApplied { madeProgress = true; continue }

            // Pointing pairs/triples: a box's candidates confined to one line clear that line outside the box.
            var pointingApplied = false
            for boxRow in 0..<3 where !pointingApplied {
                for boxColumn in 0..<3 where !pointingApplied {
                    let box = (0..<3).flatMap { r in (0..<3).map { c in (boxRow * 3 + r) * 9 + boxColumn * 3 + c } }
                    for value in 1...9 where !pointingApplied {
                        let possible = box.filter { grid[$0] == 0 && options($0) & (1 << value) != 0 }
                        guard possible.count >= 2 else { continue }
                        let rows = Set(possible.map { $0 / 9 })
                        let columns = Set(possible.map { $0 % 9 })
                        let priorEliminations = advanced
                        if rows.count == 1, let row = rows.first {
                            for index in (row * 9)..<(row * 9 + 9) where !box.contains(index) && grid[index] == 0 && options(index) & (1 << value) != 0 {
                                excluded[index] |= 1 << value; advanced += 1; score += 12
                            }
                            pointingApplied = advanced > priorEliminations
                        } else if columns.count == 1, let column = columns.first {
                            for index in stride(from: column, to: 81, by: 9) where !box.contains(index) && grid[index] == 0 && options(index) & (1 << value) != 0 {
                                excluded[index] |= 1 << value; advanced += 1; score += 12
                            }
                            pointingApplied = advanced > priorEliminations
                        }
                    }
                }
            }
            if pointingApplied { madeProgress = true }
        }

        var nodes = 0
        if grid.contains(0) {
            let effort = SudokuSolver.searchEffort(grid)
            nodes = effort.nodes
            score += min(900, effort.nodes * 16 + effort.depth * 20)
        }
        // Empty cells only add a modest baseline; the solver's actual work dominates the grade.
        score += (81 - clues.filter { $0 != 0 }.count) * 2
        return SudokuRating(score: score, nakedSingles: naked, hiddenSingles: hidden, candidateTechniques: advanced, searchNodes: nodes)
    }
}

enum SudokuGenerator {
    nonisolated static func generate(difficulty: SudokuDifficulty) -> SudokuPuzzle {
        let targetEmpties = (difficulty.emptyRange.lowerBound + difficulty.emptyRange.upperBound) / 2
        var best: SudokuPuzzle?
        var bestDistance = Int.max

        // Independent randomized attempts let the measured solver effort tune the selected level.
        for _ in 0..<3 {
            let solution = SudokuSolver.makeCompletedGrid()
            var clues = solution
            var indices = Array(0..<81)
            indices.shuffle()
            let target = targetEmpties + Int.random(in: -1...1)
            var removed = 0
            for index in indices where removed < target {
                let previous = clues[index]
                clues[index] = 0
                if SudokuSolver.countSolutions(clues, limit: 2) == 1 {
                    removed += 1
                } else {
                    clues[index] = previous
                }
            }
            let rating = SudokuDifficultyRater.rate(clues).score
            let candidate = SudokuPuzzle(clues: clues, solution: solution, difficulty: difficulty, rating: rating)
            let distance = abs(rating - difficulty.targetEffort) + abs(removed - targetEmpties) * 8
            if distance < bestDistance {
                best = candidate
                bestDistance = distance
            }
        }
        // Every removed clue was uniqueness-checked, so even a constrained board remains valid.
        return best ?? SudokuPuzzle(clues: Array(repeating: 0, count: 81), solution: SudokuSolver.makeCompletedGrid(), difficulty: difficulty, rating: 0)
    }
}

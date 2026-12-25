import Combine
import Foundation

enum Difficulty: String, CaseIterable, Identifiable, Hashable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case expert = "Expert"

    var id: String { rawValue }

    var rows: Int {
        switch self {
        case .beginner: return 9
        case .intermediate: return 16
        case .expert: return 16
        }
    }

    var columns: Int {
        switch self {
        case .beginner: return 9
        case .intermediate: return 16
        case .expert: return 30
        }
    }

    var mineCount: Int {
        switch self {
        case .beginner: return 10
        case .intermediate: return 40
        case .expert: return 99
        }
    }
}

struct Cell: Identifiable, Equatable {
    let id: Int
    var isMine = false
    var isFlagged = false
    var isRevealed = false
    var adjacentMines = 0
}

enum GameStatus: Equatable {
    case ready
    case playing
    case won
    case lost
}

@MainActor
final class GameModel: ObservableObject {
    @Published private(set) var difficulty: Difficulty
    @Published private(set) var cells: [Cell]
    @Published private(set) var status: GameStatus = .ready

    private var startedAt: Date?
    private var finalElapsedSeconds = 0

    init(difficulty: Difficulty = .beginner) {
        self.difficulty = difficulty
        cells = Self.makeCells(for: difficulty)
    }

    var rows: Int { difficulty.rows }
    var columns: Int { difficulty.columns }
    var mineCount: Int { difficulty.mineCount }
    var isGameOver: Bool { status == .won || status == .lost }

    var flagCount: Int {
        cells.reduce(0) { $0 + ($1.isFlagged ? 1 : 0) }
    }

    var flagsRemaining: Int {
        mineCount - flagCount
    }

    var elapsedSeconds: Int {
        guard let startedAt else { return 0 }
        guard status == .playing else { return finalElapsedSeconds }
        return max(0, Int(Date().timeIntervalSince(startedAt)))
    }

    func startNewGame(difficulty newDifficulty: Difficulty? = nil) {
        if let newDifficulty {
            difficulty = newDifficulty
        }
        cells = Self.makeCells(for: difficulty)
        status = .ready
        startedAt = nil
        finalElapsedSeconds = 0
    }

    func revealCell(at index: Int) {
        guard cells.indices.contains(index), !isGameOver else { return }
        guard !cells[index].isRevealed, !cells[index].isFlagged else { return }

        if status == .ready {
            placeMines(safeIndex: index)
            startedAt = Date()
            status = .playing
        }

        if cells[index].isMine {
            revealMines()
            finishGame(with: .lost)
            return
        }

        revealSafeRegion(from: index)

        if cells.allSatisfy({ $0.isMine || $0.isRevealed }) {
            flagMines()
            finishGame(with: .won)
        }
    }

    func toggleFlag(at index: Int) {
        guard cells.indices.contains(index), !isGameOver else { return }
        guard !cells[index].isRevealed else { return }

        if cells[index].isFlagged {
            cells[index].isFlagged = false
        } else {
            guard flagCount < mineCount else { return }
            cells[index].isFlagged = true
        }
    }

    private static func makeCells(for difficulty: Difficulty) -> [Cell] {
        (0..<(difficulty.rows * difficulty.columns)).map { Cell(id: $0) }
    }

    private func placeMines(safeIndex: Int) {
        let protectedIndexes = Set([safeIndex] + neighborIndices(of: safeIndex))
        var candidates = (0..<cells.count).filter { !protectedIndexes.contains($0) }
        var generator = SystemRandomNumberGenerator()
        var mineIndexes: [Int] = []

        precondition(mineCount <= candidates.count, "Not enough cells for mines")

        for _ in 0..<mineCount {
            let candidateIndex = Int.random(in: 0..<candidates.count, using: &generator)
            mineIndexes.append(candidates.remove(at: candidateIndex))
        }

        let mineIndexSet = Set(mineIndexes)
        cells = cells.map { cell in
            var updatedCell = cell
            updatedCell.isMine = mineIndexSet.contains(cell.id)
            updatedCell.adjacentMines = neighborIndices(of: cell.id).reduce(0) { result, neighbor in
                result + (mineIndexSet.contains(neighbor) ? 1 : 0)
            }
            return updatedCell
        }
    }

    private func revealSafeRegion(from startIndex: Int) {
        var stack = [startIndex]
        var visited = Set<Int>()

        while let index = stack.popLast() {
            guard !visited.contains(index) else { continue }
            visited.insert(index)

            let cell = cells[index]
            guard !cell.isMine, !cell.isRevealed, !cell.isFlagged else { continue }
            cells[index].isRevealed = true

            if cell.adjacentMines == 0 {
                let neighbors = neighborIndices(of: index).filter { neighbor in
                    !cells[neighbor].isMine && !cells[neighbor].isRevealed && !cells[neighbor].isFlagged
                }
                stack.append(contentsOf: neighbors)
            }
        }
    }

    private func revealMines() {
        cells = cells.map { cell in
            guard cell.isMine else { return cell }
            var updatedCell = cell
            updatedCell.isRevealed = true
            return updatedCell
        }
    }

    private func flagMines() {
        cells = cells.map { cell in
            guard cell.isMine else { return cell }
            var updatedCell = cell
            updatedCell.isFlagged = true
            return updatedCell
        }
    }

    private func finishGame(with newStatus: GameStatus) {
        if let startedAt {
            finalElapsedSeconds = max(0, Int(Date().timeIntervalSince(startedAt)))
        }
        status = newStatus
    }

    private func neighborIndices(of index: Int) -> [Int] {
        let row = index / columns
        let column = index % columns
        var neighbors: [Int] = []

        for rowOffset in -1...1 {
            for columnOffset in -1...1 {
                guard rowOffset != 0 || columnOffset != 0 else { continue }
                let neighborRow = row + rowOffset
                let neighborColumn = column + columnOffset
                guard (0..<rows).contains(neighborRow), (0..<columns).contains(neighborColumn) else { continue }
                neighbors.append(neighborRow * columns + neighborColumn)
            }
        }

        return neighbors
    }
}

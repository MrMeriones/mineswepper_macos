import XCTest
@testable import Minesweeper

@MainActor
final class GameModelTests: XCTestCase {
    func testFirstRevealIsSafeAndPlacesCorrectMines() {
        let model = GameModel(difficulty: .beginner)

        model.revealCell(at: 40)

        XCTAssertEqual(model.status, .playing)
        XCTAssertFalse(model.cells[40].isMine)
        XCTAssertEqual(model.cells.filter { $0.isMine }.count, model.mineCount)
        assertAdjacentCounts(in: model)
    }

    func testFlagCanBeAddedAndRemoved() {
        let model = GameModel()

        model.toggleFlag(at: 0)
        XCTAssertTrue(model.cells[0].isFlagged)
        XCTAssertEqual(model.flagsRemaining, model.mineCount - 1)

        model.toggleFlag(at: 0)
        XCTAssertFalse(model.cells[0].isFlagged)
        XCTAssertEqual(model.flagsRemaining, model.mineCount)
    }

    func testFlagCountCannotExceedMineCount() {
        let model = GameModel()

        for index in 0..<model.mineCount {
            model.toggleFlag(at: index)
        }
        model.toggleFlag(at: model.mineCount)

        XCTAssertEqual(model.flagCount, model.mineCount)
        XCTAssertEqual(model.flagsRemaining, 0)
    }

    func testRevealingMineEndsGameAndRevealsAllMines() {
        let model = GameModel()
        model.revealCell(at: 0)

        guard let mineIndex = model.cells.firstIndex(where: { $0.isMine }) else {
            XCTFail("Expected at least one mine")
            return
        }
        model.revealCell(at: mineIndex)

        XCTAssertEqual(model.status, .lost)
        XCTAssertTrue(model.cells.filter { $0.isMine }.allSatisfy { $0.isRevealed })
    }

    func testRevealingEverySafeCellWins() {
        let model = GameModel()
        model.revealCell(at: 0)

        for index in model.cells.indices {
            let cell = model.cells[index]
            if !cell.isMine && !cell.isRevealed {
                model.revealCell(at: index)
            }
        }

        XCTAssertEqual(model.status, .won)
        XCTAssertTrue(model.cells.filter { $0.isMine }.allSatisfy { $0.isFlagged })
    }

    func testNewGameResetsBoardAndDifficulty() {
        let model = GameModel()
        model.revealCell(at: 0)

        model.startNewGame(difficulty: .expert)

        XCTAssertEqual(model.difficulty, .expert)
        XCTAssertEqual(model.rows, 16)
        XCTAssertEqual(model.columns, 30)
        XCTAssertEqual(model.status, .ready)
        XCTAssertEqual(model.elapsedSeconds, 0)
        XCTAssertTrue(model.cells.allSatisfy { !$0.isMine && !$0.isRevealed && !$0.isFlagged })
    }

    private func assertAdjacentCounts(in model: GameModel) {
        for cell in model.cells {
            let row = cell.id / model.columns
            let column = cell.id % model.columns
            var expected = 0

            for rowOffset in -1...1 {
                for columnOffset in -1...1 {
                    guard rowOffset != 0 || columnOffset != 0 else { continue }
                    let neighborRow = row + rowOffset
                    let neighborColumn = column + columnOffset
                    guard (0..<model.rows).contains(neighborRow), (0..<model.columns).contains(neighborColumn) else { continue }
                    if model.cells[neighborRow * model.columns + neighborColumn].isMine {
                        expected += 1
                    }
                }
            }

            XCTAssertEqual(cell.adjacentMines, expected, "Unexpected count for cell \(cell.id)")
        }
    }
}

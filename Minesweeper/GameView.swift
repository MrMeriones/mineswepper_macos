import AppKit
import SwiftUI

struct GameView: View {
    @StateObject private var model = GameModel()

    private var cellSize: CGFloat {
        switch model.difficulty {
        case .beginner: return 38
        case .intermediate: return 30
        case .expert: return 20
        }
    }

    private var gridItems: [GridItem] {
        Array(repeating: GridItem(.fixed(cellSize)), count: model.columns)
    }

    private var statusText: String {
        switch model.status {
        case .ready: return "Make your first move"
        case .playing: return "Game in progress"
        case .won: return "You win!"
        case .lost: return "Game over"
        }
    }

    private var statusColor: Color {
        switch model.status {
        case .won: return .green
        case .lost: return .red
        default: return .primary
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            VStack(spacing: 16) {
                header
                difficultyPicker
                statusBar
                board
                instructions
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(NSColor.windowBackgroundColor))
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Minesweeper")
                    .font(.title.bold())
                Text("Clear the board without hitting a mine")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: { model.startNewGame() }) {
                Label("New Game", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var difficultyPicker: some View {
        Picker("Difficulty", selection: Binding(
            get: { model.difficulty },
            set: { model.startNewGame(difficulty: $0) }
        )) {
            ForEach(Difficulty.allCases) { difficulty in
                Text(difficulty.rawValue).tag(difficulty)
            }
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .accessibilityLabel("Difficulty")
    }

    private var statusBar: some View {
        HStack(spacing: 20) {
            Label("\(model.flagsRemaining)", systemImage: "flag.fill")
                .accessibilityLabel("\(model.flagsRemaining) flags remaining")
            Spacer()
            Text(statusText)
                .font(.headline)
                .foregroundStyle(statusColor)
            Spacer()
            Label("\(model.elapsedSeconds)", systemImage: "clock.fill")
                .accessibilityLabel("\(model.elapsedSeconds) seconds elapsed")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(NSColor.quaternaryLabel).opacity(0.12))
        )
    }

    private var board: some View {
        LazyVGrid(columns: gridItems, spacing: 2) {
            ForEach(model.cells) { cell in
                CellView(
                    cell: cell,
                    size: cellSize,
                    inputEnabled: !model.isGameOver,
                    revealAction: { model.revealCell(at: cell.id) },
                    flagAction: { model.toggleFlag(at: cell.id) }
                )
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(NSColor.quaternaryLabel).opacity(0.12))
        )
    }

    private var instructions: some View {
        Text("Left-click to reveal • Right-click or Control-click to flag")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}

struct GameView_Previews: PreviewProvider {
    static var previews: some View {
        GameView()
    }
}

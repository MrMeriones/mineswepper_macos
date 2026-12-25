import AppKit
import SwiftUI

struct CellView: NSViewRepresentable {
    let cell: Cell
    let size: CGFloat
    let inputEnabled: Bool
    let revealAction: () -> Void
    let flagAction: () -> Void

    func makeNSView(context: Context) -> CellNSView {
        let view = CellNSView(frame: NSRect(x: 0, y: 0, width: size, height: size))
        view.configure(
            cell: cell,
            size: size,
            inputEnabled: inputEnabled,
            revealAction: revealAction,
            flagAction: flagAction
        )
        return view
    }

    func updateNSView(_ nsView: CellNSView, context: Context) {
        nsView.configure(
            cell: cell,
            size: size,
            inputEnabled: inputEnabled,
            revealAction: revealAction,
            flagAction: flagAction
        )
    }
}

final class CellNSView: NSView {
    private var cell = Cell(id: 0)
    private var inputEnabled = true
    private var revealAction: (() -> Void)?
    private var flagAction: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        cell: Cell,
        size: CGFloat,
        inputEnabled: Bool,
        revealAction: @escaping () -> Void,
        flagAction: @escaping () -> Void
    ) {
        self.cell = cell
        self.inputEnabled = inputEnabled
        self.revealAction = revealAction
        self.flagAction = flagAction

        let targetSize = NSSize(width: size, height: size)
        if frame.size != targetSize {
            setFrameSize(targetSize)
        }
        needsDisplay = true
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        guard inputEnabled, !cell.isRevealed else { return }

        if event.modifierFlags.contains(.control) {
            flagAction?()
        } else {
            revealAction?()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        guard inputEnabled, !cell.isRevealed else { return }
        flagAction?()
    }

    override func draw(_ dirtyRect: NSRect) {
        let cellRect = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: cellRect, xRadius: 4, yRadius: 4)

        fillColor.setFill()
        path.fill()

        borderColor.setStroke()
        path.lineWidth = 1
        path.stroke()

        guard cell.isRevealed || cell.isFlagged else { return }

        if cell.isRevealed {
            if cell.isMine {
                drawCenteredText(
                    "✹",
                    font: .systemFont(ofSize: max(12, bounds.height * 0.55), weight: .bold),
                    color: .systemRed
                )
            } else if cell.adjacentMines > 0 {
                drawCenteredText(
                    "\(cell.adjacentMines)",
                    font: .systemFont(ofSize: max(11, bounds.height * 0.48), weight: .bold),
                    color: numberColor
                )
            }
        } else if cell.isFlagged {
            drawCenteredText(
                "⚑",
                font: .systemFont(ofSize: max(12, bounds.height * 0.5), weight: .bold),
                color: .systemOrange
            )
        }
    }

    private var fillColor: NSColor {
        if cell.isRevealed {
            return cell.isMine
                ? NSColor.systemRed.withAlphaComponent(0.22)
                : NSColor.quaternaryLabel.withAlphaComponent(0.10)
        }
        if cell.isFlagged {
            return NSColor.systemOrange.withAlphaComponent(0.16)
        }
        return NSColor.quaternaryLabel.withAlphaComponent(0.24)
    }

    private var borderColor: NSColor {
        NSColor.separator.withAlphaComponent(0.5)
    }

    private var numberColor: NSColor {
        switch cell.adjacentMines {
        case 1: return NSColor.systemBlue
        case 2: return NSColor.systemGreen
        case 3: return NSColor.systemRed
        case 4: return NSColor.systemPurple
        case 5: return NSColor.systemBrown
        case 6: return NSColor.systemTeal
        case 7: return NSColor.label
        default: return NSColor.secondaryLabel
        }
    }

    private func drawCenteredText(_ text: String, font: NSFont, color: NSColor) {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let textSize = attributedText.size()
        let textRect = NSRect(
            x: 0,
            y: (bounds.height - textSize.height) / 2,
            width: bounds.width,
            height: textSize.height
        )
        attributedText.draw(in: textRect)
    }
}

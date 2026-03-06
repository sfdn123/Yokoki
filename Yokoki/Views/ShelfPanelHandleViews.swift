import AppKit

final class ShelfPanelMoveHandleView: NSView {
    var edge: ShelfPanelEdge = .left {
        didSet {
            needsDisplay = true
        }
    }

    var onDragBegan: ((NSPoint) -> Void)?
    var onDragChanged: ((NSPoint) -> Void)?
    var onDragEnded: (() -> Void)?

    override var isOpaque: Bool {
        false
    }

    override func mouseDown(with event: NSEvent) {
        onDragBegan?(screenPoint(for: event))
    }

    override func mouseDragged(with event: NSEvent) {
        onDragChanged?(screenPoint(for: event))
    }

    override func mouseUp(with event: NSEvent) {
        onDragEnded?()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let gripSize: NSSize
        switch edge {
        case .left, .right:
            gripSize = NSSize(width: 4, height: 32)
        case .top, .bottom:
            gripSize = NSSize(width: 32, height: 4)
        }

        let gripRect = NSRect(
            x: (bounds.width - gripSize.width) / 2,
            y: (bounds.height - gripSize.height) / 2,
            width: gripSize.width,
            height: gripSize.height
        )
        let gripPath = NSBezierPath(
            roundedRect: gripRect,
            xRadius: gripSize.width / 2,
            yRadius: gripSize.height / 2
        )

        NSColor.white.withAlphaComponent(0.45).setFill()
        gripPath.fill()
    }

    private func screenPoint(for event: NSEvent) -> NSPoint {
        guard let window else { return .zero }
        return window.convertPoint(toScreen: event.locationInWindow)
    }
}

final class ShelfPanelResizeHandleView: NSView {
    var onDragBegan: ((NSPoint) -> Void)?
    var onDragChanged: ((NSPoint) -> Void)?
    var onDragEnded: (() -> Void)?

    override var isOpaque: Bool {
        false
    }

    override func mouseDown(with event: NSEvent) {
        onDragBegan?(screenPoint(for: event))
    }

    override func mouseDragged(with event: NSEvent) {
        onDragChanged?(screenPoint(for: event))
    }

    override func mouseUp(with event: NSEvent) {
        onDragEnded?()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        NSColor.white.withAlphaComponent(0.5).setStroke()
        for index in 0..<3 {
            let offset = CGFloat(index) * 4
            let path = NSBezierPath()
            path.move(to: NSPoint(x: bounds.minX + 5 + offset, y: bounds.minY + 5))
            path.line(to: NSPoint(x: bounds.maxX - 5, y: bounds.maxY - 5 - offset))
            path.lineWidth = 1.5
            path.stroke()
        }
    }

    private func screenPoint(for event: NSEvent) -> NSPoint {
        guard let window else { return .zero }
        return window.convertPoint(toScreen: event.locationInWindow)
    }
}

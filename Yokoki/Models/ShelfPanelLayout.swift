import AppKit

enum ShelfPanelEdge {
    case left
    case right
    case top
    case bottom

    var isVertical: Bool {
        switch self {
        case .left, .right:
            return true
        case .top, .bottom:
            return false
        }
    }

    func distance(to point: NSPoint, in visibleFrame: NSRect) -> CGFloat {
        switch self {
        case .left:
            return abs(point.x - visibleFrame.minX)
        case .right:
            return abs(visibleFrame.maxX - point.x)
        case .top:
            return abs(visibleFrame.maxY - point.y)
        case .bottom:
            return abs(point.y - visibleFrame.minY)
        }
    }
}

struct ShelfPanelLayout {
    var edge: ShelfPanelEdge
    var thickness: CGFloat
    var span: CGFloat
    var offset: CGFloat

    static func defaultLayout(in visibleFrame: NSRect) -> ShelfPanelLayout {
        let span = visibleFrame.height * Constants.shelfSpanRatio
        let offset = visibleFrame.minY + (visibleFrame.height - span) / 2
        return ShelfPanelLayout(
            edge: .left,
            thickness: Constants.shelfThickness,
            span: span,
            offset: offset
        ).clamped(to: visibleFrame)
    }

    func clamped(to visibleFrame: NSRect) -> ShelfPanelLayout {
        var layout = self
        let maxThicknessBase = edge.isVertical ? visibleFrame.width : visibleFrame.height
        let maxSpanBase = edge.isVertical ? visibleFrame.height : visibleFrame.width

        layout.thickness = min(
            max(layout.thickness, Constants.minimumShelfThickness),
            min(Constants.maximumShelfThickness, maxThicknessBase * 0.45)
        )
        layout.span = min(
            max(layout.span, Constants.minimumShelfSpan),
            maxSpanBase * Constants.maximumShelfSpanRatio
        )

        let maxOffset: CGFloat
        switch edge {
        case .left, .right:
            maxOffset = visibleFrame.maxY - layout.span
            layout.offset = min(max(layout.offset, visibleFrame.minY), maxOffset)
        case .top, .bottom:
            maxOffset = visibleFrame.maxX - layout.span
            layout.offset = min(max(layout.offset, visibleFrame.minX), maxOffset)
        }

        return layout
    }

    func visibleFrame(in visibleFrame: NSRect) -> NSRect {
        let layout = clamped(to: visibleFrame)
        switch layout.edge {
        case .left:
            return NSRect(
                x: visibleFrame.minX,
                y: layout.offset,
                width: layout.thickness,
                height: layout.span
            )
        case .right:
            return NSRect(
                x: visibleFrame.maxX - layout.thickness,
                y: layout.offset,
                width: layout.thickness,
                height: layout.span
            )
        case .top:
            return NSRect(
                x: layout.offset,
                y: visibleFrame.maxY - layout.thickness,
                width: layout.span,
                height: layout.thickness
            )
        case .bottom:
            return NSRect(
                x: layout.offset,
                y: visibleFrame.minY,
                width: layout.span,
                height: layout.thickness
            )
        }
    }

    func hiddenFrame(in visibleFrame: NSRect) -> NSRect {
        let frame = self.visibleFrame(in: visibleFrame)
        switch edge {
        case .left:
            return frame.offsetBy(dx: -frame.width, dy: 0)
        case .right:
            return frame.offsetBy(dx: frame.width, dy: 0)
        case .top:
            return frame.offsetBy(dx: 0, dy: frame.height)
        case .bottom:
            return frame.offsetBy(dx: 0, dy: -frame.height)
        }
    }
}

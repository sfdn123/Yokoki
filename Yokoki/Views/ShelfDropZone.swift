import AppKit
import SwiftUI

final class ShelfDropZoneView: NSView {
    var store: ShelfStore?
    private var isDragOver = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForDraggedTypes([.fileURL])
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard hasFileURLs(sender) else { return [] }
        isDragOver = true
        needsDisplay = true
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard hasFileURLs(sender) else { return [] }
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        isDragOver = false
        needsDisplay = true
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        isDragOver = false
        needsDisplay = true

        guard let urls = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL], !urls.isEmpty else {
            return false
        }

        DispatchQueue.main.async { [weak self] in
            self?.store?.add(urls: urls)
        }
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if isDragOver {
            NSColor.controlAccentColor.withAlphaComponent(0.2).setFill()
            let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 8, yRadius: 8)
            path.fill()

            NSColor.controlAccentColor.withAlphaComponent(0.5).setStroke()
            path.lineWidth = 2
            path.stroke()
        }
    }

    private func hasFileURLs(_ sender: NSDraggingInfo) -> Bool {
        sender.draggingPasteboard.canReadObject(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        )
    }
}

struct ShelfDropZoneRepresentable: NSViewRepresentable {
    let store: ShelfStore

    func makeNSView(context: Context) -> ShelfDropZoneView {
        let view = ShelfDropZoneView()
        view.store = store
        return view
    }

    func updateNSView(_ nsView: ShelfDropZoneView, context: Context) {
        nsView.store = store
    }
}

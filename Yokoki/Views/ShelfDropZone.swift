import AppKit
import SwiftUI

enum ExternalFileDrag {
    private static let supportedDraggedTypes: [NSPasteboard.PasteboardType] = {
        let promiseTypes = NSFilePromiseReceiver.readableDraggedTypes.map {
            NSPasteboard.PasteboardType($0)
        }
        return [.fileURL] + promiseTypes
    }()

    static func registerDraggedTypes(on view: NSView) {
        view.registerForDraggedTypes(supportedDraggedTypes)
    }

    static func canRead(from pasteboard: NSPasteboard) -> Bool {
        let hasFileURLs = pasteboard.canReadObject(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        )
        let hasFilePromises = pasteboard.canReadObject(
            forClasses: [NSFilePromiseReceiver.self],
            options: nil
        )
        return hasFileURLs || hasFilePromises
    }

    @discardableResult
    static func receiveURLs(from pasteboard: NSPasteboard, onReceive: @escaping ([URL]) -> Void) -> Bool {
        var didReceivePayload = false

        if let urls = pasteboard.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL], !urls.isEmpty {
            didReceivePayload = true
            DispatchQueue.main.async {
                onReceive(urls)
            }
        }

        if let receivers = pasteboard.readObjects(
            forClasses: [NSFilePromiseReceiver.self],
            options: nil
        ) as? [NSFilePromiseReceiver], !receivers.isEmpty {
            didReceivePayload = true
            receivePromisedFiles(from: receivers, onReceive: onReceive)
        }

        return didReceivePayload
    }

    private static func receivePromisedFiles(
        from receivers: [NSFilePromiseReceiver],
        onReceive: @escaping ([URL]) -> Void
    ) {
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("YokokiPromises", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)

        do {
            try FileManager.default.createDirectory(
                at: destination,
                withIntermediateDirectories: true
            )
        } catch {
            print("[Yokoki] Failed to create file promise directory: \(error)")
            return
        }

        let operationQueue = OperationQueue()
        operationQueue.qualityOfService = .userInitiated

        for receiver in receivers {
            receiver.receivePromisedFiles(
                atDestination: destination,
                options: [:],
                operationQueue: operationQueue
            ) { fileURL, error in
                guard error == nil else {
                    print("[Yokoki] Failed to receive promised file: \(error!.localizedDescription)")
                    return
                }

                DispatchQueue.main.async {
                    onReceive([fileURL])
                }
            }
        }
    }
}

final class ShelfDropZoneView: NSView {
    var store: ShelfStore?
    var onDragStateChanged: ((Bool) -> Void)?
    private var isDragOver = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        ExternalFileDrag.registerDraggedTypes(on: self)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        ExternalFileDrag.registerDraggedTypes(on: self)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard hasFilePayload(sender) else { return [] }
        isDragOver = true
        needsDisplay = true
        onDragStateChanged?(true)
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard hasFilePayload(sender) else { return [] }
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        isDragOver = false
        needsDisplay = true
        onDragStateChanged?(false)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        isDragOver = false
        needsDisplay = true
        onDragStateChanged?(false)

        return ExternalFileDrag.receiveURLs(from: sender.draggingPasteboard) { [weak self] urls in
            self?.store?.add(urls: urls)
        }
    }

    override func concludeDragOperation(_ sender: NSDraggingInfo?) {
        super.concludeDragOperation(sender)
        isDragOver = false
        needsDisplay = true
        onDragStateChanged?(false)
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

    private func hasFilePayload(_ sender: NSDraggingInfo) -> Bool {
        ExternalFileDrag.canRead(from: sender.draggingPasteboard)
    }
}

struct ShelfDropZoneRepresentable: NSViewRepresentable {
    let store: ShelfStore
    let onDragStateChanged: (Bool) -> Void

    func makeNSView(context: Context) -> ShelfDropZoneView {
        let view = ShelfDropZoneView()
        view.store = store
        view.onDragStateChanged = onDragStateChanged
        return view
    }

    func updateNSView(_ nsView: ShelfDropZoneView, context: Context) {
        nsView.store = store
        nsView.onDragStateChanged = onDragStateChanged
    }
}

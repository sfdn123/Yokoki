import AppKit

final class DragMonitor {
    private var dragMonitor: Any?
    private var mouseUpMonitor: Any?
    private let triggerFrameProvider: () -> NSRect?
    private let onDragStart: () -> Void
    private let onDragEnd: () -> Void
    private var isTrackingFileDrag = false

    init(
        triggerFrameProvider: @escaping () -> NSRect?,
        onDragStart: @escaping () -> Void,
        onDragEnd: @escaping () -> Void
    ) {
        self.triggerFrameProvider = triggerFrameProvider
        self.onDragStart = onDragStart
        self.onDragEnd = onDragEnd
    }

    func start() {
        let trusted = checkAccessibility()
        print("[Yokoki] DragMonitor.start() accessibility=\(trusted)")

        dragMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] event in
            self?.handleDrag(event: event)
        }
        print("[Yokoki] Global drag monitor registered: \(dragMonitor != nil)")

        mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            self?.handleDragEnded()
        }
        print("[Yokoki] Global mouse up monitor registered: \(mouseUpMonitor != nil)")
    }

    func stop() {
        if let monitor = dragMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = mouseUpMonitor { NSEvent.removeMonitor(monitor) }
        dragMonitor = nil
        mouseUpMonitor = nil
        resetCurrentDrag()
    }

    private func handleDrag(event: NSEvent) {
        guard event.type == .leftMouseDragged else { return }
        guard isSupportedFileDragInProgress() else { return }
        guard !isTrackingFileDrag else { return }

        let mouseLocation = NSEvent.mouseLocation
        guard let triggerFrame = currentTriggerFrame(), triggerFrame.contains(mouseLocation) else { return }

        isTrackingFileDrag = true
        print("[Yokoki] File drag entered shelf trigger zone")
        notifyOnMain { [weak self] in self?.onDragStart() }
    }

    private func handleDragEnded() {
        guard isTrackingFileDrag else { return }
        resetCurrentDrag()
        print("[Yokoki] File drag ended")
        notifyOnMain { [weak self] in self?.onDragEnd() }
    }

    @discardableResult
    private func checkAccessibility() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        if !trusted {
            print("[Yokoki] WARNING: Accessibility permission NOT granted. Global monitors will not work.")
            print("[Yokoki] Go to System Settings > Privacy & Security > Accessibility and add this app.")
        }
        return trusted
    }

    private func resetCurrentDrag() {
        isTrackingFileDrag = false
    }

    private func currentTriggerFrame() -> NSRect? {
        if Thread.isMainThread {
            return triggerFrameProvider()
        }

        return DispatchQueue.main.sync {
            triggerFrameProvider()
        }
    }

    private func isSupportedFileDragInProgress() -> Bool {
        let dragPasteboard = NSPasteboard(name: .drag)
        return ExternalFileDrag.canRead(from: dragPasteboard)
    }

    private func notifyOnMain(_ action: @escaping () -> Void) {
        DispatchQueue.main.async(execute: action)
    }

    deinit {
        stop()
    }
}

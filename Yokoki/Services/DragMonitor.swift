import AppKit

final class DragMonitor {
    private var dragMonitor: Any?
    private var mouseUpMonitor: Any?
    private var keyMonitor: Any?
    private let triggerFrameProvider: () -> NSRect?
    private let onDragStart: () -> Void
    private let onDragEnd: () -> Void
    private let onShowShortcut: () -> Void
    private var isTrackingFileDrag = false

    init(
        triggerFrameProvider: @escaping () -> NSRect?,
        onDragStart: @escaping () -> Void,
        onDragEnd: @escaping () -> Void,
        onShowShortcut: @escaping () -> Void
    ) {
        self.triggerFrameProvider = triggerFrameProvider
        self.onDragStart = onDragStart
        self.onDragEnd = onDragEnd
        self.onShowShortcut = onShowShortcut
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

        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyDown(event)
        }
        print("[Yokoki] Global key monitor registered: \(keyMonitor != nil)")
    }

    func stop() {
        if let monitor = dragMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = mouseUpMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = keyMonitor { NSEvent.removeMonitor(monitor) }
        dragMonitor = nil
        mouseUpMonitor = nil
        keyMonitor = nil
        resetCurrentDrag()
    }

    private func handleDrag(event: NSEvent) {
        guard event.type == .leftMouseDragged else { return }
        guard !isTrackingFileDrag else { return }
        guard isSupportedFileDragInProgress() else { return }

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

    private func handleKeyDown(_ event: NSEvent) {
        guard event.charactersIgnoringModifiers?.lowercased() == "a" else { return }
        print("[Yokoki] A key detected globally")
        notifyOnMain { [weak self] in self?.onShowShortcut() }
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

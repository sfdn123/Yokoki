import AppKit

final class DragMonitor {
    private var dragMonitor: Any?
    private var keyMonitor: Any?
    private let onEdgeDrag: () -> Void
    private var edgeDebounceTimer: Timer?

    init(onEdgeDrag: @escaping () -> Void) {
        self.onEdgeDrag = onEdgeDrag
    }

    func start() {
        let trusted = checkAccessibility()
        print("[Yokoki] DragMonitor.start() accessibility=\(trusted)")

        dragMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] event in
            self?.handleDrag(event: event)
        }
        print("[Yokoki] Global drag monitor registered: \(dragMonitor != nil)")

        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyDown(event)
        }
        print("[Yokoki] Global key monitor registered: \(keyMonitor != nil)")
    }

    func stop() {
        if let monitor = dragMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = keyMonitor { NSEvent.removeMonitor(monitor) }
        dragMonitor = nil
        keyMonitor = nil
    }

    private func handleDrag(event: NSEvent) {
        guard let screen = NSScreen.main else { return }
        let mouseLocation = NSEvent.mouseLocation
        let screenRight = screen.frame.maxX

        let distanceFromRight = screenRight - mouseLocation.x
        guard distanceFromRight <= Constants.edgeTriggerZone else { return }
        scheduleEdgeTrigger(distanceFromRight: distanceFromRight)
    }

    private func handleKeyDown(_ event: NSEvent) {
        guard event.charactersIgnoringModifiers?.lowercased() == "a" else { return }
        print("[Yokoki] A key detected globally")
        DispatchQueue.main.async { [weak self] in
            self?.onEdgeDrag()
        }
    }

    private func scheduleEdgeTrigger(distanceFromRight: CGFloat) {
        edgeDebounceTimer?.invalidate()
        edgeDebounceTimer = Timer.scheduledTimer(
            withTimeInterval: Constants.edgeTriggerDebounceDelay,
            repeats: false
        ) { [weak self] _ in
            print("[Yokoki] Edge drag triggered (distance=\(distanceFromRight))")
            self?.onEdgeDrag()
        }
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

    deinit {
        edgeDebounceTimer?.invalidate()
        stop()
    }
}

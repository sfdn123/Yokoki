import AppKit
import SwiftUI

final class ShelfPanelController {
    private var panel: NSPanel?
    private let store: ShelfStore
    private var autoHideTimer: Timer?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    init(store: ShelfStore) {
        self.store = store
        setupPanel()
    }

    private func setupPanel() {
        guard let visibleFrame = NSScreen.main?.visibleFrame else {
            print("[Yokoki] setupPanel: no main screen!")
            return
        }

        let panel = NSPanel(
            contentRect: panelFrame(x: 0, in: visibleFrame),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.isMovableByWindowBackground = false
        panel.animationBehavior = .utilityWindow

        let visualEffect = NSVisualEffectView(frame: panelFrame(x: 0, in: visibleFrame))
        visualEffect.autoresizingMask = [.width, .height]
        visualEffect.material = .hudWindow
        visualEffect.blendingMode = .behindWindow
        visualEffect.state = .active
        panel.contentView?.addSubview(visualEffect)

        let shelfView = ShelfView(store: store)
        let hostingView = NSHostingView(rootView: shelfView)
        hostingView.frame = panelFrame(x: 0, in: visibleFrame)
        hostingView.autoresizingMask = [.width, .height]
        panel.contentView?.addSubview(hostingView)

        self.panel = panel
        print("[Yokoki] setupPanel: panel created successfully")
    }

    func showShelf() {
        guard let panel, let visibleFrame = NSScreen.main?.visibleFrame else {
            print("[Yokoki] showShelf: panel=\(panel != nil), screen=\(NSScreen.main != nil)")
            return
        }

        if panel.isVisible {
            print("[Yokoki] showShelf: already visible, resetting timer")
            resetAutoHideTimer()
            return
        }

        let targetX = visibleFrame.maxX - Constants.shelfWidth

        // Start off-screen to the right
        panel.setFrame(panelFrame(x: visibleFrame.maxX, in: visibleFrame), display: true)
        panel.orderFrontRegardless()

        print("[Yokoki] showShelf: animating to x=\(targetX)")

        animatePanel(
            panel,
            to: panelFrame(x: targetX, in: visibleFrame),
            timingFunction: .easeOut
        )

        resetAutoHideTimer()
    }

    func hideShelf() {
        guard let panel, let visibleFrame = NSScreen.main?.visibleFrame else { return }

        autoHideTimer?.invalidate()
        autoHideTimer = nil

        animatePanel(
            panel,
            to: panelFrame(x: visibleFrame.maxX, in: visibleFrame),
            timingFunction: .easeIn
        ) {
            panel.orderOut(nil)
        }
    }

    func resetAutoHideTimer() {
        autoHideTimer?.invalidate()
        guard store.items.isEmpty else {
            autoHideTimer = nil
            return
        }
        autoHideTimer = Timer.scheduledTimer(withTimeInterval: Constants.autoHideDelay, repeats: false) { [weak self] _ in
            self?.hideShelf()
        }
    }

    private func panelFrame(x: CGFloat, in visibleFrame: NSRect) -> NSRect {
        NSRect(
            x: x,
            y: visibleFrame.minY,
            width: Constants.shelfWidth,
            height: visibleFrame.height
        )
    }

    private func animatePanel(
        _ panel: NSPanel,
        to frame: NSRect,
        timingFunction: CAMediaTimingFunctionName,
        completion: (() -> Void)? = nil
    ) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = Constants.animationDuration
            context.timingFunction = CAMediaTimingFunction(name: timingFunction)
            panel.animator().setFrame(frame, display: true)
        }, completionHandler: {
            completion?()
        })
    }
}

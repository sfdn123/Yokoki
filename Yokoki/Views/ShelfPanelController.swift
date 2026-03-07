import AppKit
import Combine
import SwiftUI

final class ShelfPanelController {
    private struct PanelFrames {
        let content: NSRect
        let moveHandle: NSRect
        let resizeHandle: NSRect
    }

    private var panel: NSPanel?
    private let store: ShelfStore
    private let settings: AppSettings
    private var autoHideTimer: Timer?
    private var cancellables = Set<AnyCancellable>()
    private var isExternalDragActive = false

    private var layout: ShelfPanelLayout?
    private var moveGrabFraction: CGFloat = 0.5
    private var resizeStartLocation: NSPoint?
    private var resizeStartLayout: ShelfPanelLayout?

    private var visualEffectView: NSVisualEffectView?
    private var tintView: NSView?
    private var hostingView: NSHostingView<ShelfView>?
    private var moveHandleView: ShelfPanelMoveHandleView?
    private var resizeHandleView: ShelfPanelResizeHandleView?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    var activeEdge: ShelfPanelEdge {
        layout?.edge ?? .left
    }

    var triggerFrame: NSRect? {
        guard let visibleFrame = primaryVisibleFrame else { return nil }
        guard settings.isDesktopShelfEnabled else { return nil }
        return resolvedLayout(in: visibleFrame).triggerFrame(in: visibleFrame)
    }

    private var primaryVisibleFrame: NSRect? {
        NSScreen.primaryVisibleFrame
    }

    private var canAutoHide: Bool {
        settings.isDesktopShelfEnabled && isVisible && !isExternalDragActive && store.items.isEmpty
    }

    init(store: ShelfStore, settings: AppSettings) {
        self.store = store
        self.settings = settings
        setupPanel()
        bindStore()
        bindSettings()
    }

    private func bindStore() {
        store.$items
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.refreshTintColor()
                guard self.isVisible else { return }
                self.resetAutoHideTimer()
            }
            .store(in: &cancellables)
    }

    private func setupPanel() {
        guard let visibleFrame = primaryVisibleFrame else {
            print("[Yokoki] setupPanel: no primary screen!")
            return
        }

        let initialLayout = settings.restoredLayout(in: visibleFrame)
        layout = initialLayout

        let panel = NSPanel(
            contentRect: initialLayout.visibleFrame(in: visibleFrame),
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
        panel.alphaValue = CGFloat(settings.panelOpacity)

        self.panel = panel
        installContentViews(in: panel)
        applyLayout(initialLayout, in: visibleFrame, display: false)

        print("[Yokoki] setupPanel: panel created successfully")
    }

    func showShelf() {
        guard settings.isDesktopShelfEnabled else { return }
        guard let panel, let visibleFrame = primaryVisibleFrame else {
            print("[Yokoki] showShelf: panel=\(panel != nil), primaryScreen=\(primaryVisibleFrame != nil)")
            return
        }

        let visibleLayout = resolvedLayout(in: visibleFrame)
        if panel.isVisible {
            resetAutoHideTimer()
            return
        }

        applyLayout(visibleLayout, in: visibleFrame, display: false)
        panel.setFrame(visibleLayout.hiddenFrame(in: visibleFrame), display: true)
        panel.orderFrontRegardless()

        animatePanel(
            panel,
            to: visibleLayout.visibleFrame(in: visibleFrame),
            timingFunction: .easeOut
        )

        resetAutoHideTimer()
    }

    func setExternalDragActive(_ isActive: Bool) {
        isExternalDragActive = isActive
        if isActive {
            cancelAutoHideTimer()
        } else {
            resetAutoHideTimer()
        }
    }

    func hideShelf() {
        guard let panel, let visibleFrame = primaryVisibleFrame else { return }
        guard panel.isVisible else { return }

        cancelAutoHideTimer()

        let visibleLayout = resolvedLayout(in: visibleFrame)
        animatePanel(
            panel,
            to: visibleLayout.hiddenFrame(in: visibleFrame),
            timingFunction: .easeIn
        ) {
            panel.orderOut(nil)
        }
    }

    func resetAutoHideTimer() {
        cancelAutoHideTimer()
        guard canAutoHide else { return }
        autoHideTimer = Timer.scheduledTimer(withTimeInterval: Constants.autoHideDelay, repeats: false) { [weak self] _ in
            self?.hideShelf()
        }
    }

    private func installContentViews(in panel: NSPanel) {
        guard let contentView = panel.contentView else { return }

        let bounds = contentView.bounds
        let frames = panelFrames(in: bounds, edge: activeEdge)

        let visualEffect = NSVisualEffectView(frame: bounds)
        visualEffect.material = .hudWindow
        visualEffect.blendingMode = .behindWindow
        visualEffect.state = .active
        visualEffect.wantsLayer = true
        visualEffect.layer?.cornerRadius = Constants.panelCornerRadius
        visualEffect.layer?.masksToBounds = true
        contentView.addSubview(visualEffect)
        visualEffectView = visualEffect

        let tintView = NSView(frame: bounds)
        tintView.wantsLayer = true
        tintView.layer?.backgroundColor = tintColor.cgColor
        tintView.layer?.cornerRadius = Constants.panelCornerRadius
        tintView.layer?.masksToBounds = true
        contentView.addSubview(tintView)
        self.tintView = tintView

        let hostingView = NSHostingView(rootView: makeShelfView(contentSize: frames.content.size))
        hostingView.frame = frames.content
        contentView.addSubview(hostingView)
        self.hostingView = hostingView

        let moveHandleView = ShelfPanelMoveHandleView(frame: frames.moveHandle)
        moveHandleView.edge = activeEdge
        moveHandleView.onDragBegan = { [weak self] point in
            self?.beginMove(at: point)
        }
        moveHandleView.onDragChanged = { [weak self] point in
            self?.updateMove(to: point)
        }
        moveHandleView.onDragEnded = { [weak self] in
            self?.endMove()
        }
        contentView.addSubview(moveHandleView)
        self.moveHandleView = moveHandleView

        let resizeHandleView = ShelfPanelResizeHandleView(frame: frames.resizeHandle)
        resizeHandleView.onDragBegan = { [weak self] point in
            self?.beginResize(at: point)
        }
        resizeHandleView.onDragChanged = { [weak self] point in
            self?.updateResize(to: point)
        }
        resizeHandleView.onDragEnded = { [weak self] in
            self?.endResize()
        }
        contentView.addSubview(resizeHandleView)
        self.resizeHandleView = resizeHandleView
    }

    private func resolvedLayout(in visibleFrame: NSRect) -> ShelfPanelLayout {
        let nextLayout = (layout ?? ShelfPanelLayout.defaultLayout(in: visibleFrame)).clamped(to: visibleFrame)
        layout = nextLayout
        return nextLayout
    }

    private func applyLayout(_ nextLayout: ShelfPanelLayout, in visibleFrame: NSRect, display: Bool = true) {
        let resolved = nextLayout.clamped(to: visibleFrame)
        layout = resolved
        settings.store(layout: resolved)
        panel?.setFrame(resolved.visibleFrame(in: visibleFrame), display: display)
        layoutContentViews()
    }

    private func bindSettings() {
        settings.$panelOpacity
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] opacity in
                self?.applyPanelOpacity(opacity)
            }
            .store(in: &cancellables)

        settings.$preferredEdge
            .dropFirst()
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] edge in
                self?.applyPreferredEdge(edge)
            }
            .store(in: &cancellables)

        settings.$isDesktopShelfEnabled
            .dropFirst()
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] isEnabled in
                self?.applyDesktopShelfEnabled(isEnabled)
            }
            .store(in: &cancellables)
    }

    private func layoutContentViews() {
        guard let panel, let contentView = panel.contentView else { return }

        let bounds = contentView.bounds
        let frames = panelFrames(in: bounds, edge: activeEdge)
        visualEffectView?.frame = bounds
        tintView?.frame = bounds
        refreshTintColor()
        hostingView?.frame = frames.content
        hostingView?.rootView = makeShelfView(contentSize: frames.content.size)
        moveHandleView?.edge = activeEdge
        moveHandleView?.frame = frames.moveHandle
        resizeHandleView?.frame = frames.resizeHandle
    }

    private func makeShelfView(contentSize: CGSize) -> ShelfView {
        ShelfView(
            store: store,
            edge: activeEdge,
            contentSize: contentSize,
            onExternalDragStateChanged: { [weak self] isActive in
                guard let self else { return }
                self.setExternalDragActive(isActive)
                if isActive {
                    self.showShelf()
                }
            }
        )
    }

    private func panelFrames(in bounds: NSRect, edge: ShelfPanelEdge) -> PanelFrames {
        PanelFrames(
            content: bounds.insetBy(dx: Constants.panelContentInset, dy: Constants.panelContentInset),
            moveHandle: moveHandleFrame(in: bounds, edge: edge),
            resizeHandle: resizeHandleFrame(in: bounds, edge: edge)
        )
    }

    private func moveHandleFrame(in bounds: NSRect, edge: ShelfPanelEdge) -> NSRect {
        switch edge {
        case .left:
            return NSRect(
                x: Constants.panelContentInset / 2,
                y: (bounds.height - Constants.panelDragHandleLength) / 2,
                width: Constants.panelDragHandleThickness,
                height: Constants.panelDragHandleLength
            )
        case .right:
            return NSRect(
                x: bounds.maxX - Constants.panelDragHandleThickness - (Constants.panelContentInset / 2),
                y: (bounds.height - Constants.panelDragHandleLength) / 2,
                width: Constants.panelDragHandleThickness,
                height: Constants.panelDragHandleLength
            )
        case .top:
            return NSRect(
                x: (bounds.width - Constants.panelDragHandleLength) / 2,
                y: bounds.maxY - Constants.panelDragHandleThickness - (Constants.panelContentInset / 2),
                width: Constants.panelDragHandleLength,
                height: Constants.panelDragHandleThickness
            )
        case .bottom:
            return NSRect(
                x: (bounds.width - Constants.panelDragHandleLength) / 2,
                y: Constants.panelContentInset / 2,
                width: Constants.panelDragHandleLength,
                height: Constants.panelDragHandleThickness
            )
        }
    }

    private func resizeHandleFrame(in bounds: NSRect, edge: ShelfPanelEdge) -> NSRect {
        switch edge {
        case .left:
            return NSRect(
                x: bounds.maxX - Constants.panelResizeHandleSize - Constants.panelResizeHandleInset,
                y: Constants.panelResizeHandleInset,
                width: Constants.panelResizeHandleSize,
                height: Constants.panelResizeHandleSize
            )
        case .right:
            return NSRect(
                x: Constants.panelResizeHandleInset,
                y: Constants.panelResizeHandleInset,
                width: Constants.panelResizeHandleSize,
                height: Constants.panelResizeHandleSize
            )
        case .top:
            return NSRect(
                x: bounds.maxX - Constants.panelResizeHandleSize - Constants.panelResizeHandleInset,
                y: Constants.panelResizeHandleInset,
                width: Constants.panelResizeHandleSize,
                height: Constants.panelResizeHandleSize
            )
        case .bottom:
            return NSRect(
                x: bounds.maxX - Constants.panelResizeHandleSize - Constants.panelResizeHandleInset,
                y: bounds.maxY - Constants.panelResizeHandleSize - Constants.panelResizeHandleInset,
                width: Constants.panelResizeHandleSize,
                height: Constants.panelResizeHandleSize
            )
        }
    }

    private func beginMove(at screenPoint: NSPoint) {
        guard let visibleFrame = primaryVisibleFrame else { return }
        cancelAutoHideTimer()

        let currentLayout = resolvedLayout(in: visibleFrame)
        let currentFrame = currentLayout.visibleFrame(in: visibleFrame)
        moveGrabFraction = gripFraction(for: screenPoint, within: currentFrame, edge: currentLayout.edge)
    }

    private func updateMove(to screenPoint: NSPoint) {
        guard let visibleFrame = primaryVisibleFrame else { return }

        var nextLayout = resolvedLayout(in: visibleFrame)
        let nextEdge = nearestEdge(to: screenPoint, in: visibleFrame)
        nextLayout.edge = nextEdge

        switch nextEdge {
        case .left, .right:
            nextLayout.offset = screenPoint.y - (nextLayout.span * moveGrabFraction)
        case .top, .bottom:
            nextLayout.offset = screenPoint.x - (nextLayout.span * moveGrabFraction)
        }

        applyLayout(nextLayout, in: visibleFrame)
    }

    private func endMove() {
        moveGrabFraction = 0.5
        resetAutoHideTimer()
    }

    private func beginResize(at screenPoint: NSPoint) {
        guard let visibleFrame = primaryVisibleFrame else { return }
        cancelAutoHideTimer()
        resizeStartLocation = screenPoint
        resizeStartLayout = resolvedLayout(in: visibleFrame)
    }

    private func updateResize(to screenPoint: NSPoint) {
        guard
            let startLocation = resizeStartLocation,
            let startLayout = resizeStartLayout,
            let visibleFrame = primaryVisibleFrame
        else {
            return
        }

        let deltaX = screenPoint.x - startLocation.x
        let deltaY = screenPoint.y - startLocation.y
        var nextLayout = startLayout

        switch startLayout.edge {
        case .left:
            nextLayout.thickness = startLayout.thickness + deltaX
            nextLayout.span = startLayout.span + deltaY
        case .right:
            nextLayout.thickness = startLayout.thickness - deltaX
            nextLayout.span = startLayout.span + deltaY
        case .top:
            nextLayout.thickness = startLayout.thickness - deltaY
            nextLayout.span = startLayout.span + deltaX
        case .bottom:
            nextLayout.thickness = startLayout.thickness + deltaY
            nextLayout.span = startLayout.span + deltaX
        }

        applyLayout(nextLayout, in: visibleFrame)
    }

    private func endResize() {
        resizeStartLocation = nil
        resizeStartLayout = nil
        resetAutoHideTimer()
    }

    private func nearestEdge(to point: NSPoint, in visibleFrame: NSRect) -> ShelfPanelEdge {
        let candidates: [ShelfPanelEdge] = [.left, .right, .top, .bottom]
        return candidates.min { lhs, rhs in
            lhs.distance(to: point, in: visibleFrame) < rhs.distance(to: point, in: visibleFrame)
        } ?? .left
    }

    private func gripFraction(for point: NSPoint, within frame: NSRect, edge: ShelfPanelEdge) -> CGFloat {
        let rawFraction: CGFloat
        switch edge {
        case .left, .right:
            rawFraction = frame.height == 0 ? 0.5 : (point.y - frame.minY) / frame.height
        case .top, .bottom:
            rawFraction = frame.width == 0 ? 0.5 : (point.x - frame.minX) / frame.width
        }

        return min(max(rawFraction, 0), 1)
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

    private var tintColor: NSColor {
        let baseColor = store.items.isEmpty ? NSColor.systemBlue : NSColor.systemPurple
        return baseColor.withAlphaComponent(Constants.panelTintOpacity)
    }

    private func cancelAutoHideTimer() {
        autoHideTimer?.invalidate()
        autoHideTimer = nil
    }

    private func refreshTintColor() {
        tintView?.layer?.backgroundColor = tintColor.cgColor
    }

    private func applyPanelOpacity(_ opacity: Double) {
        panel?.alphaValue = CGFloat(opacity)
    }

    private func applyPreferredEdge(_ edge: ShelfPanelEdge) {
        guard let visibleFrame = primaryVisibleFrame else { return }
        let currentLayout = resolvedLayout(in: visibleFrame)
        guard currentLayout.edge != edge else { return }
        let nextLayout = currentLayout.reanchored(to: edge, in: visibleFrame)
        applyLayout(nextLayout, in: visibleFrame)
    }

    private func applyDesktopShelfEnabled(_ isEnabled: Bool) {
        guard isEnabled else {
            isExternalDragActive = false
            hideShelf()
            return
        }

        guard let visibleFrame = primaryVisibleFrame else { return }
        let restoredLayout = settings.restoredLayout(in: visibleFrame)
        applyLayout(restoredLayout, in: visibleFrame, display: false)
    }
}

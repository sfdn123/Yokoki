import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarController: MenuBarController?
    private(set) var shelfPanelController: ShelfPanelController?
    private var dragMonitor: DragMonitor?
    let shelfStore = ShelfStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("[Yokoki] applicationDidFinishLaunching")

        shelfPanelController = ShelfPanelController(store: shelfStore)
        print("[Yokoki] Panel created: \(shelfPanelController != nil)")

        menuBarController = MenuBarController(
            onShowShelf: { [weak self] in
                print("[Yokoki] Menu: Show Shelf tapped")
                self?.toggleShelf()
            },
            onQuit: { NSApp.terminate(nil) }
        )

        dragMonitor = DragMonitor(
            onDragStart: { [weak self] in
                print("[Yokoki] Drag detected -> keep shelf open")
                self?.shelfPanelController?.setExternalDragActive(true)
                self?.showShelf()
            },
            onDragEnd: { [weak self] in
                print("[Yokoki] Drag ended -> restore shelf auto-hide")
                self?.shelfPanelController?.setExternalDragActive(false)
            },
            onShowShortcut: { [weak self] in
                print("[Yokoki] A key detected -> showShelf")
                self?.showShelf()
            }
        )
        dragMonitor?.start()
    }

    func toggleShelf() {
        guard let panel = shelfPanelController else {
            print("[Yokoki] toggleShelf: panel is nil!")
            return
        }
        print("[Yokoki] toggleShelf: isVisible=\(panel.isVisible)")
        if panel.isVisible {
            panel.hideShelf()
        } else {
            panel.showShelf()
        }
    }

    func showShelf() {
        print("[Yokoki] showShelf called")
        shelfPanelController?.showShelf()
    }

    func hideShelf() {
        shelfPanelController?.hideShelf()
    }
}

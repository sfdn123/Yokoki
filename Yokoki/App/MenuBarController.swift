import AppKit

final class MenuBarController {
    private var statusItem: NSStatusItem
    private let onShowShelf: () -> Void
    private let onQuit: () -> Void

    init(onShowShelf: @escaping () -> Void, onQuit: @escaping () -> Void) {
        self.onShowShelf = onShowShelf
        self.onQuit = onQuit

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "tray.and.arrow.down", accessibilityDescription: "Yokoki")
        }

        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let showItem = NSMenuItem(title: "Show Shelf", action: #selector(showShelfAction), keyEquivalent: "s")
        showItem.target = self
        menu.addItem(showItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitAction), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    @objc private func showShelfAction() {
        onShowShelf()
    }

    @objc private func quitAction() {
        onQuit()
    }
}

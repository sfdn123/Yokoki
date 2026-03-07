import AppKit

final class MenuBarController: NSObject, NSMenuItemValidation {
    private var statusItem: NSStatusItem
    private let settings: AppSettings
    private let onShowShelf: () -> Void
    private let onAddFiles: () -> Void
    private let onOpenSettings: () -> Void
    private let onQuit: () -> Void

    init(
        settings: AppSettings,
        onShowShelf: @escaping () -> Void,
        onAddFiles: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.settings = settings
        self.onShowShelf = onShowShelf
        self.onAddFiles = onAddFiles
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.title = "Yokoki"
            button.toolTip = "Yokoki"
        }

        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let showItem = NSMenuItem(title: "Show Shelf", action: #selector(showShelfAction), keyEquivalent: "s")
        showItem.target = self
        menu.addItem(showItem)

        let addFilesItem = NSMenuItem(title: "Add Files...", action: #selector(addFilesAction), keyEquivalent: "")
        addFilesItem.target = self
        menu.addItem(addFilesItem)

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettingsAction), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitAction), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    @objc private func showShelfAction() {
        onShowShelf()
    }

    @objc private func addFilesAction() {
        onAddFiles()
    }

    @objc private func openSettingsAction() {
        onOpenSettings()
    }

    @objc private func quitAction() {
        onQuit()
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(showShelfAction) || menuItem.action == #selector(addFilesAction) {
            return settings.isDesktopShelfEnabled
        }

        return true
    }
}

import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    let appSettings = AppSettings()
    let shelfStore = ShelfStore()

    private var menuBarController: MenuBarController?
    private(set) var shelfPanelController: ShelfPanelController?
    private var settingsWindowController: SettingsWindowController?
    private var dragMonitor: DragMonitor?
    private var isPresentingAddFilesPanel = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("[Yokoki] applicationDidFinishLaunching")
        configureControllers()
        startMonitors()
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
            revealShelf()
        }
    }

    func showShelf() {
        print("[Yokoki] showShelf called")
        shelfPanelController?.showShelf()
    }

    func hideShelf() {
        shelfPanelController?.hideShelf()
    }

    private func configureControllers() {
        shelfPanelController = ShelfPanelController(store: shelfStore, settings: appSettings)
        print("[Yokoki] Panel created: \(shelfPanelController != nil)")
        settingsWindowController = SettingsWindowController(settings: appSettings)

        menuBarController = MenuBarController(
            settings: appSettings,
            onShowShelf: { [weak self] in
                print("[Yokoki] Menu: Show Shelf tapped")
                self?.toggleShelf()
            },
            onAddFiles: { [weak self] in
                print("[Yokoki] Menu: Add Files tapped")
                self?.presentAddFilesPanel()
            },
            onOpenSettings: { [weak self] in
                self?.openSettings()
            },
            onQuit: { NSApp.terminate(nil) }
        )
    }

    private func startMonitors() {
        dragMonitor = DragMonitor(
            triggerFrameProvider: { [weak self] in
                self?.shelfPanelController?.triggerFrame
            },
            onDragStart: { [weak self] in
                print("[Yokoki] File drag near shelf -> keep shelf open")
                self?.beginShelfInteraction()
            },
            onDragEnd: { [weak self] in
                print("[Yokoki] File drag ended -> restore shelf auto-hide")
                self?.endShelfInteraction()
            }
        )
        dragMonitor?.start()
    }

    private func openSettings() {
        settingsWindowController?.show()
    }

    private func presentAddFilesPanel() {
        guard appSettings.isDesktopShelfEnabled, !isPresentingAddFilesPanel else { return }

        isPresentingAddFilesPanel = true
        beginShelfInteraction()
        activateApp()
        defer {
            endShelfInteraction()
            isPresentingAddFilesPanel = false
        }

        let openPanel = makeAddFilesPanel()
        if openPanel.runModal() == .OK {
            importFiles(openPanel.urls)
        }
    }

    private func importFiles(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        shelfStore.add(urls: urls)
        revealShelf()
    }

    private func beginShelfInteraction() {
        shelfPanelController?.setExternalDragActive(true)
        revealShelf()
    }

    private func endShelfInteraction() {
        shelfPanelController?.setExternalDragActive(false)
    }

    private func revealShelf() {
        showShelf()
    }

    private func activateApp() {
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makeAddFilesPanel() -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.title = "Add Files to Yokoki"
        panel.message = "Choose files to keep in Yokoki."
        panel.prompt = "Add"
        panel.allowsMultipleSelection = true
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        panel.resolvesAliases = true
        return panel
    }
}

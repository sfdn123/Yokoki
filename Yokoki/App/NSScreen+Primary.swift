import AppKit

extension NSScreen {
    static var primaryVisibleFrame: NSRect? {
        screens.first?.visibleFrame
    }
}

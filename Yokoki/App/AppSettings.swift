import AppKit
import Combine

final class AppSettings: ObservableObject {
    private enum Keys {
        static let desktopShelfEnabled = "desktopShelfEnabled"
        static let shelfEdge = "shelfEdge"
        static let shelfThickness = "shelfThickness"
        static let shelfSpan = "shelfSpan"
        static let shelfOffset = "shelfOffset"
    }

    private let defaults: UserDefaults

    @Published var isDesktopShelfEnabled: Bool {
        didSet {
            guard isDesktopShelfEnabled != oldValue else { return }
            defaults.set(isDesktopShelfEnabled, forKey: Keys.desktopShelfEnabled)
        }
    }

    @Published var preferredEdge: ShelfPanelEdge {
        didSet {
            guard preferredEdge != oldValue else { return }
            defaults.set(preferredEdge.rawValue, forKey: Keys.shelfEdge)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isDesktopShelfEnabled = defaults.object(forKey: Keys.desktopShelfEnabled) as? Bool ?? true
        self.preferredEdge = ShelfPanelEdge(rawValue: defaults.string(forKey: Keys.shelfEdge) ?? "") ?? .left
    }

    func restoredLayout(in visibleFrame: NSRect) -> ShelfPanelLayout {
        let defaultLayout = ShelfPanelLayout
            .defaultLayout(in: visibleFrame)
            .reanchored(to: preferredEdge, in: visibleFrame)

        guard
            let storedThickness = defaults.object(forKey: Keys.shelfThickness) as? Double,
            let storedSpan = defaults.object(forKey: Keys.shelfSpan) as? Double,
            let storedOffset = defaults.object(forKey: Keys.shelfOffset) as? Double
        else {
            return defaultLayout
        }

        return ShelfPanelLayout(
            edge: preferredEdge,
            thickness: CGFloat(storedThickness),
            span: CGFloat(storedSpan),
            offset: CGFloat(storedOffset)
        ).clamped(to: visibleFrame)
    }

    func store(layout: ShelfPanelLayout) {
        if preferredEdge != layout.edge {
            preferredEdge = layout.edge
        } else {
            defaults.set(layout.edge.rawValue, forKey: Keys.shelfEdge)
        }

        defaults.set(Double(layout.thickness), forKey: Keys.shelfThickness)
        defaults.set(Double(layout.span), forKey: Keys.shelfSpan)
        defaults.set(Double(layout.offset), forKey: Keys.shelfOffset)
    }
}

import AppKit
import Combine

final class ShelfStore: ObservableObject {
    @Published var items: [ShelfItem] = []

    private let thumbnailService = ThumbnailService()

    func add(urls: [URL]) {
        for url in urls {
            guard !containsItem(for: url) else { continue }
            let item = makeItem(url: url)
            items.append(item)
            requestThumbnailUpdate(for: item)
        }
    }

    func remove(item: ShelfItem) {
        items.removeAll { $0.id == item.id }
    }

    func removeAll() {
        items.removeAll()
    }

    private func containsItem(for url: URL) -> Bool {
        items.contains { $0.url == url }
    }

    private func makeItem(url: URL) -> ShelfItem {
        // Always start with a system icon so we never show a long spinner state.
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
        return ShelfItem(url: url, thumbnail: icon)
    }

    private func requestThumbnailUpdate(for item: ShelfItem) {
        thumbnailService.generateThumbnail(for: item.url) { [weak self] image in
            guard let image else { return }
            DispatchQueue.main.async {
                self?.updateThumbnail(image, forItemID: item.id)
            }
        }
    }

    private func updateThumbnail(_ image: NSImage, forItemID itemID: UUID) {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[index].thumbnail = image
    }
}

import AppKit
import Combine

final class ShelfStore: ObservableObject {
    @Published var items: [ShelfItem] = []

    private let thumbnailService = ThumbnailService()
    private var knownURLs = Set<URL>()

    func add(urls: [URL]) {
        for url in urls {
            let normalizedURL = normalizedFileURL(for: url)
            guard !knownURLs.contains(normalizedURL) else { continue }
            let item = makeItem(url: normalizedURL)
            append(item)
            requestThumbnailUpdate(for: item)
        }
    }

    func remove(item: ShelfItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        knownURLs.remove(items[index].url)
        items.remove(at: index)
    }

    func removeAll() {
        items.removeAll()
        knownURLs.removeAll()
    }

    private func normalizedFileURL(for url: URL) -> URL {
        url.standardizedFileURL.resolvingSymlinksInPath()
    }

    private func append(_ item: ShelfItem) {
        knownURLs.insert(item.url)
        items.append(item)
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

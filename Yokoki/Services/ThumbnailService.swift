import AppKit
import QuickLookThumbnailing

final class ThumbnailService {
    private let size = CGSize(width: Constants.thumbnailSize, height: Constants.thumbnailSize)

    func generateThumbnail(for url: URL, completion: @escaping (NSImage?) -> Void) {
        let request = QLThumbnailGenerator.Request(
            fileAt: url,
            size: size,
            scale: NSScreen.main?.backingScaleFactor ?? 2.0,
            representationTypes: .thumbnail
        )

        QLThumbnailGenerator.shared.generateRepresentations(for: request) { thumbnail, _, error in
            if let thumbnail {
                completion(thumbnail.nsImage)
            } else {
                let icon = NSWorkspace.shared.icon(forFile: url.path)
                icon.size = NSSize(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
                completion(icon)
            }
        }
    }
}

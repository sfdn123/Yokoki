import AppKit

struct ShelfItem: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let fileName: String
    let dateAdded: Date
    var thumbnail: NSImage?
    var isValid: Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    init(url: URL, thumbnail: NSImage? = nil) {
        self.id = UUID()
        self.url = url
        self.fileName = url.lastPathComponent
        self.dateAdded = Date()
        self.thumbnail = thumbnail
    }

    static func == (lhs: ShelfItem, rhs: ShelfItem) -> Bool {
        lhs.id == rhs.id
    }
}

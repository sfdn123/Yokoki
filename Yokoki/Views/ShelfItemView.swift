import SwiftUI

struct ShelfItemView: View {
    let item: ShelfItem
    let store: ShelfStore

    var body: some View {
        VStack(spacing: 2) {
            if let thumbnail = item.thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
                    .cornerRadius(6)
            } else {
                ProgressView()
                    .frame(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
            }

            Text(item.fileName)
                .font(.system(size: 9))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .foregroundColor(item.isValid ? .primary : .secondary)
        }
        .frame(width: Constants.shelfWidth - 8)
        .opacity(item.isValid ? 1.0 : 0.5)
        .onDrag {
            NSItemProvider(object: item.url as NSURL)
        }
        .contextMenu {
            Button("Reveal in Finder") {
                NSWorkspace.shared.selectFile(item.url.path, inFileViewerRootedAtPath: "")
            }
            Button("Remove") {
                withAnimation {
                    store.remove(item: item)
                }
            }
        }
    }
}

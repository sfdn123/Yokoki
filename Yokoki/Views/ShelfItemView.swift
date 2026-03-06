import SwiftUI

struct ShelfItemView: View {
    let item: ShelfItem
    let store: ShelfStore
    let edge: ShelfPanelEdge
    let contentSize: CGSize

    var body: some View {
        Group {
            if edge.isVertical {
                verticalItem
            } else {
                horizontalItem
            }
        }
        .opacity(item.isValid ? 1.0 : 0.5)
        .onDrag {
            let provider = NSItemProvider(object: item.url as NSURL)
            DispatchQueue.main.async {
                withAnimation {
                    store.remove(item: item)
                }
            }
            return provider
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

    private var verticalItem: some View {
        VStack(spacing: 2) {
            thumbnailView(size: Constants.thumbnailSize)

            Text(item.fileName)
                .font(.system(size: 9))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .foregroundColor(item.isValid ? .primary : .secondary)
        }
        .frame(width: max(contentSize.width - 8, Constants.minimumShelfThickness - 8))
    }

    private var horizontalItem: some View {
        HStack(spacing: 8) {
            thumbnailView(size: Constants.horizontalThumbnailSize)

            Text(item.fileName)
                .font(.system(size: 11))
                .lineLimit(2)
                .foregroundColor(item.isValid ? .primary : .secondary)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(
            width: max(Constants.horizontalItemWidth, contentSize.height * 2),
            height: max(contentSize.height - 8, 1)
        )
    }

    @ViewBuilder
    private func thumbnailView(size: CGFloat) -> some View {
        if let thumbnail = item.thumbnail {
            Image(nsImage: thumbnail)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .cornerRadius(6)
        } else {
            ProgressView()
                .frame(width: size, height: size)
        }
    }
}

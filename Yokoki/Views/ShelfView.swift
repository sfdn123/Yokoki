import SwiftUI

struct ShelfView: View {
    @ObservedObject var store: ShelfStore
    let edge: ShelfPanelEdge
    let contentSize: CGSize
    let onExternalDragStateChanged: (Bool) -> Void

    var body: some View {
        Group {
            if edge.isVertical {
                verticalShelf
            } else {
                horizontalShelf
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            ShelfDropZoneRepresentable(
                store: store,
                onDragStateChanged: onExternalDragStateChanged
            )
        )
    }

    private var verticalShelf: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: Constants.itemSpacing) {
                    ForEach(store.items) { item in
                        ShelfItemView(
                            item: item,
                            store: store,
                            edge: edge,
                            contentSize: contentSize
                        )
                    }
                }
                .padding(.vertical, Constants.itemPadding)
            }

            clearButton
        }
    }

    private var horizontalShelf: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: Constants.itemSpacing) {
                    ForEach(store.items) { item in
                        ShelfItemView(
                            item: item,
                            store: store,
                            edge: edge,
                            contentSize: contentSize
                        )
                    }
                }
                .padding(.horizontal, Constants.itemPadding)
            }

            clearButton
        }
    }

    @ViewBuilder
    private var clearButton: some View {
        if !store.items.isEmpty {
            if edge.isVertical {
                Divider()
                clearButtonBody
                    .padding(6)
            } else {
                Divider()
                clearButtonBody
                    .padding(.horizontal, 8)
            }
        }
    }

    private var clearButtonBody: some View {
        Button(action: { store.removeAll() }) {
            Image(systemName: "trash")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .frame(width: 20, height: 20)
        }
        .buttonStyle(.plain)
    }
}

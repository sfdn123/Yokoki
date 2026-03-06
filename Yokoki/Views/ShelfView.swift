import SwiftUI

struct ShelfView: View {
    @ObservedObject var store: ShelfStore

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: Constants.itemSpacing) {
                    ForEach(store.items) { item in
                        ShelfItemView(item: item, store: store)
                    }
                }
                .padding(.vertical, Constants.itemPadding)
            }

            if !store.items.isEmpty {
                Divider()
                Button(action: { store.removeAll() }) {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .padding(6)
            }
        }
        .frame(width: Constants.shelfWidth)
        .background(ShelfDropZoneRepresentable(store: store))
    }
}

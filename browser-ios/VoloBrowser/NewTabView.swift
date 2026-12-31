import SwiftUI

/// The new-tab page: shortcut tiles plus recommended plain-link tiles.
struct NewTabView: View {
    let isPrivate: Bool
    let onOpen: (URL) -> Void

    private let columns = [GridItem(.adaptive(minimum: 84), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isPrivate ? "Private Tab" : "Volo Browser")
                        .font(.largeTitle.bold())
                    Text(isPrivate
                         ? "Pages you view here won't appear in history, and cookies are discarded when you close this tab."
                         : "Fast. Private. Free.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                tileSection(title: "Shortcuts", tiles: defaultShortcuts)

                if !isPrivate {
                    tileSection(title: "Recommended", tiles: recommendedTiles)
                }
            }
            .padding(20)
        }
        .background(isPrivate ? Color(.systemGray6) : Color(.systemBackground))
    }

    private func tileSection(title: String, tiles: [Shortcut]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(tiles) { tile in
                    Button {
                        if let url = tile.url { onOpen(url) }
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: tile.systemImage)
                                .font(.title2)
                                .frame(width: 52, height: 52)
                                .background(Color.accentColor.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            Text(tile.title)
                                .font(.caption)
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

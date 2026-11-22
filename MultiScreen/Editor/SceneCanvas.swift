import SwiftUI

/// Interactive preview of the scene grid: empty cells offer a menu for adding
/// content, existing items open the item editor.
struct SceneCanvas: View {
    let scene: DisplayScene
    let aspectRatio: CGFloat
    let livePreview: Bool
    var onAdd: (ItemKind, GridCell) -> Void
    var onEdit: (SceneItem) -> Void
    var onDelete: (SceneItem) -> Void

    var body: some View {
        SceneRenderView(scene: scene, live: livePreview)
            .overlay {
                GeometryReader { proxy in
                    let layout = GridLayout(scene: scene, size: proxy.size)
                    ZStack(alignment: .topLeading) {
                        ForEach(scene.emptyCells, id: \.self) { cell in
                            let frame = layout.frame(for: cell)
                            addMenu(for: cell)
                                .frame(width: frame.width, height: frame.height)
                                .offset(x: frame.minX, y: frame.minY)
                        }

                        ForEach(scene.items) { item in
                            let frame = layout.frame(for: item)
                            itemButton(for: item, cornerRadius: layout.cornerRadius)
                                .frame(width: frame.width, height: frame.height)
                                .offset(x: frame.minX, y: frame.minY)
                        }
                    }
                }
            }
            .aspectRatio(aspectRatio, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.4))
            }
    }

    private func addMenu(for cell: GridCell) -> some View {
        Menu {
            ForEach(ItemKind.allCases) { kind in
                Button {
                    onAdd(kind, cell)
                } label: {
                    Label(kind.title, systemImage: kind.systemImage)
                }
            }
        } label: {
            EmptyCellView()
        }
        .accessibilityLabel("Dodaj treść: kolumna \(cell.column + 1), wiersz \(cell.row + 1)")
    }

    private func itemButton(for item: SceneItem, cornerRadius: CGFloat) -> some View {
        Button {
            onEdit(item)
        } label: {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.5), lineWidth: 1)
                .overlay(alignment: .topLeading) {
                    Image(systemName: item.kind.systemImage)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 4))
                        .padding(4)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                onEdit(item)
            } label: {
                Label("Edytuj", systemImage: "pencil")
            }
            Button(role: .destructive) {
                onDelete(item)
            } label: {
                Label("Usuń", systemImage: "trash")
            }
        }
        .accessibilityLabel("\(item.kind.title): kolumna \(item.column + 1), wiersz \(item.row + 1)")
    }
}

private struct EmptyCellView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            .foregroundStyle(.white.opacity(0.35))
            .overlay {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(3)
            .contentShape(Rectangle())
    }
}

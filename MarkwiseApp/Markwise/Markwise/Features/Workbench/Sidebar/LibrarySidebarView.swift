#if os(macOS)
import SwiftUI
import MarkwiseCore

struct LibrarySidebarView: View {
    let libraries: [Library]
    let activeLibraryID: LibraryID
    let onSelect: (Library) -> Void
    let onCreateLibrary: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("文库")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.mutedInk)
                Spacer()
                Button(action: onCreateLibrary) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.secondaryInk)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("新建文库")
            }
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .padding(.bottom, 12)

            VStack(spacing: 3) {
                ForEach(libraries) { library in
                    Button {
                        onSelect(library)
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: library.storageKind == .database ? "books.vertical" : "folder")
                                .font(.system(size: 13, weight: .regular))
                                .frame(width: 18)
                            Text(library.name)
                                .font(.system(size: 13, weight: library.id == activeLibraryID ? .semibold : .regular))
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(palette.primaryInk)
                        .padding(.horizontal, 10)
                        .frame(height: 34)
                        .background(
                            library.id == activeLibraryID ? palette.selection : .clear,
                            in: RoundedRectangle(cornerRadius: WorkbenchTheme.compactCornerRadius)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 8)
                }
            }

            Spacer(minLength: 16)

            HStack(spacing: 8) {
                Image(systemName: "gearshape")
                Text("设置")
            }
            .font(.system(size: 12))
            .foregroundStyle(palette.secondaryInk)
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
        .frame(maxHeight: .infinity)
        .background(palette.libraryRail)
    }
}
#endif

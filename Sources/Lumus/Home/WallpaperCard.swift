import AppKit
import LumusCore
import SwiftUI

enum WallpaperCardLayout {
    static let borderWidth = 1.0
    static let lineSpacing = 2.0
    static let thumbnailAspectRatio = 16.0 / 9.0
    static let shape = RoundedRectangle(cornerRadius: LumusRadius.large, style: .continuous)
    static let thumbnailShape = RoundedRectangle(cornerRadius: LumusRadius.medium, style: .continuous)
}

struct WallpaperCard: View {
    let wallpaper: SavedWallpaper
    let library: LibraryModel
    let onOpen: () -> Void
    @State private var isHovered = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: LumusSpacing.medium) {
                WallpaperThumbnail(
                    file: library.thumbnail(of: wallpaper, for: appearance),
                    revision: library.thumbnailsRevision,
                    fallback: wallpaper.design.look(for: appearance).palette.gradient,
                )
                .overlay(alignment: .topTrailing) {
                    if wallpaper.design.followsSystemAppearance {
                        AppearanceBadge()
                            .padding(LumusSpacing.small)
                    }
                }
                details
            }
            .padding(LumusSpacing.medium)
            .lumusCard()
            .overlay {
                WallpaperCardLayout.shape
                    .strokeBorder(LumusColor.borderStrong, lineWidth: WallpaperCardLayout.borderWidth)
                    .opacity(isHovered ? 1 : 0)
            }
            .contentShape(WallpaperCardLayout.shape)
        }
        .buttonStyle(.plain)
        .hoverLift(isHovered)
        .onHover { isHovered = $0 }
        .accessibilityHint("Abre o wallpaper no editor")
    }

    private var appearance: Appearance {
        colorScheme == .dark ? .dark : .light
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: WallpaperCardLayout.lineSpacing) {
            Text(wallpaper.name)
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .lineLimit(1)
            EditedDate(date: wallpaper.modifiedAt)
        }
    }
}

private struct WallpaperThumbnail: View {
    private struct Source: Hashable {
        let file: URL
        let revision: Int
    }

    let file: URL
    let revision: Int
    let fallback: LinearGradient
    @State private var image: NSImage?

    var body: some View {
        Rectangle()
            .fill(fallback)
            .overlay {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .aspectRatio(WallpaperCardLayout.thumbnailAspectRatio, contentMode: .fit)
            .clipShape(WallpaperCardLayout.thumbnailShape)
            .task(id: Source(file: file, revision: revision)) {
                image = NSImage(contentsOf: file)
            }
            .accessibilityHidden(true)
    }
}

private struct EditedDate: View {
    let date: Date

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(EditedDateText.text(for: date, relativeTo: context.date))
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
                .lineLimit(1)
        }
    }
}

@MainActor
enum EditedDateText {
    private static let justNowInterval = 60.0
    private static let formatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Bundle.main.preferredLocalizations.first.map(Locale.init(identifier:)) ?? .current
        formatter.dateTimeStyle = .numeric
        formatter.unitsStyle = .full
        return formatter
    }()

    static func text(for date: Date, relativeTo now: Date) -> String {
        guard now.timeIntervalSince(date) >= justNowInterval else { return String(localized: "Editado agora") }
        return String(localized: "Editado \(formatter.localizedString(for: date, relativeTo: now))")
    }
}

private struct AppearanceBadge: View {
    private enum Metrics {
        static let verticalPadding = 3.0
    }

    var body: some View {
        Label("Claro e escuro", systemImage: "circle.lefthalf.filled")
            .labelStyle(.titleAndIcon)
            .lumusTextStyle(.caption)
            .foregroundStyle(LumusColor.ink900)
            .padding(.horizontal, LumusSpacing.small)
            .padding(.vertical, Metrics.verticalPadding)
            .background(LumusColor.sky200, in: .capsule)
            .fixedSize()
    }
}

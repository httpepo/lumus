import AppKit
import LumusCore
import SwiftUI

struct FontMember: Hashable, Identifiable {
    let postScriptName: String
    let styleName: String

    var id: String {
        postScriptName
    }
}

@MainActor
enum FontCatalog {
    private enum MemberField {
        static let postScriptName = 0
        static let styleName = 1
    }

    private static let regularWeight = 5
    private static let probeSize = 12.0

    static let families = NSFontManager.shared.availableFontFamilies
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }

    static func members(of family: String) -> [FontMember] {
        let members = NSFontManager.shared.availableMembers(ofFontFamily: family) ?? []
        return members.compactMap { member in
            guard member.count > MemberField.styleName,
                  let postScriptName = member[MemberField.postScriptName] as? String,
                  let styleName = member[MemberField.styleName] as? String
            else { return nil }
            return FontMember(postScriptName: postScriptName, styleName: styleName)
        }
    }

    static func family(of postScriptName: String) -> String? {
        NSFont(name: postScriptName, size: probeSize)?.familyName
    }

    static func regularPostScriptName(of family: String) -> String? {
        let regular = NSFontManager.shared.font(withFamily: family, traits: [], weight: regularWeight, size: probeSize)
        return regular?.fontName ?? members(of: family).first?.postScriptName
    }
}

@MainActor
extension TextFont {
    var familyTitle: String {
        switch self {
        case let .lumus(typography): typography.title
        case let .installed(postScriptName): FontCatalog.family(of: postScriptName) ?? postScriptName
        }
    }
}

struct FontPicker: View {
    @Binding var font: TextFont
    @State private var isPresented = false

    var body: some View {
        Button { isPresented = true } label: {
            HStack(spacing: LumusSpacing.small) {
                Text(font.familyTitle)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .foregroundStyle(LumusColor.ink600)
            }
            .lumusInputBox()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Fonte: \(font.familyTitle)")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            FontList(font: $font) { isPresented = false }
        }
    }
}

struct FontStylePicker: View {
    @Binding var font: TextFont

    var body: some View {
        if case let .installed(postScriptName) = font, let family = FontCatalog.family(of: postScriptName) {
            Picker("Estilo", selection: postScriptNameBinding) {
                ForEach(FontCatalog.members(of: family)) { member in
                    Text(member.styleName).tag(member.postScriptName)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
        } else {
            Text("Escolha uma fonte do Mac para ver os estilos")
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
        }
    }

    private var postScriptNameBinding: Binding<String> {
        Binding(
            get: {
                guard case let .installed(postScriptName) = font else { return "" }
                return postScriptName
            },
            set: { font = .installed(postScriptName: $0) },
        )
    }
}

private struct FontList: View {
    private enum Metrics {
        static let width = 300.0
        static let height = 420.0
        static let rowFontSize = 16.0
        static let rowVerticalPadding = 6.0
        static let mixedSplit = 3
    }

    private struct Choice {
        let name: String
        let isSelected: Bool
    }

    @Binding var font: TextFont
    let onPick: () -> Void
    @State private var query = ""

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.small) {
            TextField("Buscar fonte", text: $query)
                .lumusTextField()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                    if !lumusMatches.isEmpty {
                        Section {
                            ForEach(lumusMatches, id: \.self, content: lumusRow)
                        } header: {
                            header("Lumus")
                        }
                    }
                    Section {
                        ForEach(familyMatches, id: \.self, content: familyRow)
                    } header: {
                        header("Fontes do Mac")
                    }
                }
            }
        }
        .padding(LumusSpacing.medium)
        .frame(width: Metrics.width, height: Metrics.height)
        .background(LumusColor.ice50)
    }

    private var lumusMatches: [Typography] {
        Typography.allCases.filter { matches($0.title) }
    }

    private var familyMatches: [String] {
        FontCatalog.families.filter(matches)
    }

    private var selectedFamily: String? {
        guard case let .installed(postScriptName) = font else { return nil }
        return FontCatalog.family(of: postScriptName)
    }

    private func matches(_ name: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty || name.localizedStandardContains(trimmed)
    }

    private func header(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .lumusTextStyle(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(LumusColor.ink600)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Metrics.rowVerticalPadding)
            .background(LumusColor.ice50)
            .accessibilityAddTraits(.isHeader)
    }

    private func lumusRow(_ typography: Typography) -> some View {
        row(for: Choice(name: typography.title, isSelected: font == .lumus(typography))) {
            font = .lumus(typography)
        } label: {
            sample(of: typography)
        }
    }

    private func familyRow(_ family: String) -> some View {
        row(for: Choice(name: family, isSelected: selectedFamily == family)) {
            guard let postScriptName = FontCatalog.regularPostScriptName(of: family) else { return }
            font = .installed(postScriptName: postScriptName)
        } label: {
            Text(family).font(.custom(family, size: Metrics.rowFontSize))
        }
    }

    private func row(
        for choice: Choice,
        pick: @escaping () -> Void,
        @ViewBuilder label: () -> some View,
    ) -> some View {
        Button {
            pick()
            onPick()
        } label: {
            HStack {
                label()
                    .lineLimit(1)
                    .foregroundStyle(LumusColor.ink900)
                Spacer(minLength: LumusSpacing.small)
                if choice.isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(LumusColor.cornflower600)
                }
            }
            .padding(.vertical, Metrics.rowVerticalPadding)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.name)
        .accessibilityAddTraits(choice.isSelected ? .isSelected : [])
    }

    private func sample(of typography: Typography) -> Text {
        let sans = LumusTypeface.sans(.semibold).font(size: Metrics.rowFontSize)
        let serif = LumusTypeface.serifItalic.font(size: Metrics.rowFontSize)
        let title = typography.title
        switch typography {
        case .sans:
            return Text(verbatim: title).font(sans)
        case .serif:
            return Text(verbatim: title).font(serif)
        case .mixed:
            let head = Text(verbatim: String(title.prefix(Metrics.mixedSplit))).font(sans)
            let tail = Text(verbatim: String(title.dropFirst(Metrics.mixedSplit))).font(serif)
            return Text("\(head)\(tail)")
        }
    }
}

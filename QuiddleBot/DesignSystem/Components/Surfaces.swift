import SwiftUI

/// A card: the grouped-list surface color with continuous corners. Flat, like the system's
/// grouped lists: no shadow, no edge.
struct CardSurface: ViewModifier {
    var padding: CGFloat = DS.Space.l

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.Colors.surface, in: RoundedRectangle.ds(DS.Radius.card))
    }
}

extension View {
    func dsCard(padding: CGFloat = DS.Space.l) -> some View {
        modifier(CardSurface(padding: padding))
    }

    /// The screen background behind every card.
    func dsCanvas() -> some View {
        background { DS.Colors.canvas.ignoresSafeArea() }
    }

    /// The ring that marks what is selected: the word being built, the leftover tray.
    func selectionOutline(_ isSelected: Bool, radius: CGFloat, color: Color = DS.Colors.accent) -> some View {
        overlay {
            RoundedRectangle.ds(radius)
                .strokeBorder(color, lineWidth: isSelected ? 2 : 0)
        }
    }
}

/// A short note inside a screen: a one-card word, a typed score. Symbol plus text, never
/// color alone, with an optional action on the trailing side.
struct NoticeBanner: View {
    let text: String
    var systemImage: String
    var tone: StatusTone = .neutral
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At accessibility sizes the action goes under the text instead of squeezing it.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: DS.Space.m))
        layout {
            HStack(spacing: DS.Space.m) {
                Image(systemName: systemImage)
                    .foregroundStyle(DS.Colors.status(tone))
                    .accessibilityHidden(true)
                Text(text)
                    .font(DS.Typography.detail)
                    .foregroundStyle(tone == .neutral ? Color.secondary : Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let actionTitle, let action {
                // The height goes on the label, so all of it taps and not just the words.
                Button(action: action) {
                    Text(actionTitle)
                        .frame(minHeight: DS.Size.minTap)
                        .contentShape(Rectangle())
                }
                .font(DS.Typography.label)
                .buttonStyle(.borderless)
            }
        }
        .padding(.horizontal, DS.Space.l)
        .padding(.vertical, DS.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone == .neutral ? DS.Colors.surface : DS.Colors.tint(DS.Colors.status(tone)),
                    in: RoundedRectangle.ds(DS.Radius.control))
    }
}

import SwiftUI
import YearOSCore

// The editorial component set: content sits on paper, separated by hairlines,
// whitespace and dark bands. Containers are rare, sharp and shadowless.

// MARK: - Containers

/// The one container: deep paper, sharp corners, a hairline border, no shadow.
struct CardModifier: ViewModifier {
    @Environment(\.theme) private var theme
    var padding: CGFloat?
    var fill: Bool = true

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
        content
            .padding(padding ?? theme.space(2))
            .background {
                if fill && theme.cardStyle != .flat { shape.fill(theme.surface) }
            }
            .overlay {
                if theme.cardStyle != .filled { shape.strokeBorder(theme.hairline, lineWidth: theme.hairlineWidth) }
            }
    }
}

/// A quiet panel for side rails, such as a month's objectives.
struct PanelModifier: ViewModifier {
    @Environment(\.theme) private var theme
    var padding: CGFloat?

    func body(content: Content) -> some View {
        content
            .padding(padding ?? theme.space(2))
            .background(Rectangle().fill(theme.surface))
            .overlay(Rectangle().strokeBorder(theme.hairline, lineWidth: theme.hairlineWidth))
    }
}

extension View {
    /// Content on paper with a hairline frame. Kept for older screens; prefer hairline rules.
    func card(padding: CGFloat? = nil, fill: Bool = true) -> some View {
        modifier(CardModifier(padding: padding, fill: fill))
    }

    /// Deep paper, sharp corners, hairline border, no shadow.
    func panel(padding: CGFloat? = nil) -> some View {
        modifier(PanelModifier(padding: padding))
    }

    /// A hairline rule under the view.
    func hairlineBelow(_ inset: CGFloat = 0) -> some View {
        modifier(HairlineBelow(inset: inset))
    }
}

struct HairlineBelow: ViewModifier {
    @Environment(\.theme) private var theme
    var inset: CGFloat

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            Rectangle().fill(theme.hairline).frame(height: theme.hairlineWidth).padding(.leading, inset)
        }
    }
}

/// A full-width hairline.
struct Hairline: View {
    @Environment(\.theme) private var theme
    var strong = false

    var body: some View {
        Rectangle()
            .fill(strong ? theme.hairlineStrong : theme.hairline)
            .frame(height: theme.hairlineWidth)
            .accessibilityHidden(true)
    }
}

// MARK: - Type

/// A headline in the display face, with optional italic accent words in the soft accent.
/// Write accent words between asterisks: "2027 is the year of *follow-through*."
struct EditorialHeadline: View {
    @Environment(\.theme) private var theme
    var text: String
    var role: ResolvedTheme.FontRole = .pageTitle
    var alignment: TextAlignment = .leading
    var accentOnDark = false

    var body: some View {
        styled
            .multilineTextAlignment(alignment)
            .lineSpacing(0)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var styled: Text {
        let parts = text.split(separator: "*", omittingEmptySubsequences: false)
        var result = Text("")
        for (i, part) in parts.enumerated() {
            let piece = Text(String(part))
            if i.isMultiple(of: 2) {
                result = result + piece.font(theme.font(role))
            } else {
                result = result + piece.font(theme.italic(role))
                    .foregroundStyle(accentOnDark ? theme.bandMuted : theme.accentSoft)
            }
        }
        return result
    }
}

/// Editorial section heading: a quiet label over a serif title.
struct SectionHeading: View {
    @Environment(\.theme) private var theme
    var eyebrow: String?
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(0.75)) {
            if let eyebrow {
                QuietLabel(text: eyebrow)
            }
            HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
                EditorialHeadline(text: title, role: .sectionTitle)
                    .foregroundStyle(theme.ink)
                if !theme.spec.decorations.headerEmoji.isEmpty {
                    Text(theme.spec.decorations.headerEmoji)
                        .font(theme.font(.sectionTitle))
                        .accessibilityHidden(true)
                }
            }
            if let subtitle {
                Text(subtitle)
                    .font(theme.font(.helper))
                    .foregroundStyle(theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A small quiet label: 11 pt semibold, sentence case unless the theme asks for capitals.
struct QuietLabel: View {
    @Environment(\.theme) private var theme
    var text: String
    var color: Color?

    var body: some View {
        Text(text)
            .font(theme.font(.label))
            .textCase(theme.uppercaseLabels ? .uppercase : nil)
            .tracking(theme.uppercaseLabels ? 1.2 : 0.2)
            .foregroundStyle(color ?? theme.inkSecondary)
    }
}

/// A quiet label above groups of content, with an optional count on the right and a hairline below.
struct GroupLabel: View {
    @Environment(\.theme) private var theme
    var text: String
    var trailing: String?

    var body: some View {
        VStack(spacing: theme.space(0.75)) {
            HStack {
                QuietLabel(text: text)
                Spacer()
                if let trailing {
                    Text(trailing)
                        .font(theme.font(.micro))
                        .foregroundStyle(theme.inkSecondary)
                        .monospacedDigit()
                }
            }
            Hairline()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The wordmark: small serif capitals, letterspaced, with a tiny sans subtitle.
struct Wordmark: View {
    @Environment(\.theme) private var theme
    var subtitle: String? = "The operating system for your year"
    var onPhoto = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Brand.appName.uppercased())
                .font(theme.font(.wordmark))
                .tracking(theme.wordmarkTracking)
                .foregroundStyle(onPhoto ? theme.photoInk : theme.ink)
            if let subtitle {
                Text(subtitle)
                    .font(theme.font(.micro))
                    .foregroundStyle(onPhoto ? theme.photoInk.opacity(0.8) : theme.inkSecondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Brand.appName)
    }
}

// MARK: - Bands and statistics

/// A full-width black or accent strip, 56 to 72 points tall, with an italic serif label.
struct DarkBand<Trailing: View>: View {
    enum Kind { case black, accent }
    @Environment(\.theme) private var theme
    var title: String
    var kind: Kind = .black
    var number: String?
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: theme.space(2)) {
            if let number {
                Text(number)
                    .font(theme.font(.printSans(11, .semibold)))
                    .foregroundStyle(theme.bandMuted)
                    .monospacedDigit()
            }
            Text(title)
                .font(theme.italic(.sectionTitle))
                .foregroundStyle(kind == .black ? theme.onBand : theme.bandMuted)
            Spacer(minLength: 0)
            trailing()
        }
        .padding(.horizontal, theme.space(4))
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(kind == .black ? theme.band : theme.bandAccent)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isHeader)
    }
}

extension DarkBand where Trailing == EmptyView {
    init(title: String, kind: Kind = .black, number: String? = nil) {
        self.init(title: title, kind: kind, number: number) { EmptyView() }
    }
}

/// Three columns of serif numerals with tiny sans labels, split by hairlines.
struct StatisticsRow: View {
    @Environment(\.theme) private var theme
    var items: [(value: String, label: String)]
    var onDark = false

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                if index > 0 {
                    Rectangle()
                        .fill(onDark ? theme.photoInk.opacity(0.35) : theme.hairline)
                        .frame(width: theme.hairlineWidth)
                        .padding(.vertical, 2)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.value)
                        .font(theme.font(.stat))
                        .monospacedDigit()
                        .foregroundStyle(onDark ? theme.photoInk : theme.ink)
                    Text(item.label)
                        .font(theme.font(.micro))
                        .foregroundStyle(onDark ? theme.photoInk.opacity(0.85) : theme.inkSecondary)
                }
                .padding(.horizontal, index == 0 ? 0 : theme.space(2.5))
                .padding(.trailing, theme.space(2.5))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(item.value) \(item.label)")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Pillars

/// A pillar's identity is typographic: its number in deep tan beside its name.
struct AreaDot: View {
    @Environment(\.theme) private var theme
    var area: LifeArea
    var size: CGFloat = 8

    var body: some View {
        Text(area.numberLabel)
            .font(theme.font(.printSans(max(size + 2, 9), .semibold)))
            .monospacedDigit()
            .foregroundStyle(theme.goldDeep)
            .accessibilityHidden(true)
    }
}

/// "04 Body": number in deep tan, name in ink. No fill, no pill.
struct AreaBadge: View {
    @Environment(\.theme) private var theme
    var area: LifeArea
    var showsName: Bool = true

    var body: some View {
        HStack(spacing: 4) {
            Text(area.numberLabel)
                .font(theme.font(.printSans(10, .semibold)))
                .monospacedDigit()
                .foregroundStyle(theme.goldDeep)
            if showsName {
                Text(area.displayName)
                    .font(theme.font(.micro))
                    .foregroundStyle(theme.inkSecondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(area.displayName) pillar")
    }
}

struct AreaPicker: View {
    @Binding var area: LifeArea
    var label: String = "Pillar"

    var body: some View {
        Picker(label, selection: $area) {
            ForEach(LifeArea.allCases) { a in
                Text("\(a.numberLabel)  \(a.displayName)").tag(a)
            }
        }
    }
}

// MARK: - Progress

/// A hairline rule with an accent segment: the only progress indicator.
struct ProgressBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    var tint: Color?
    var height: CGFloat = 2
    var label: String = "Progress"

    var body: some View {
        let clamped = min(max(progress.isFinite ? progress : 0, 0), 1)
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(theme.hairline).frame(height: theme.hairlineWidth)
                Rectangle()
                    .fill(tint ?? theme.accent)
                    .frame(width: geo.size.width * clamped, height: min(height, 3))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: clamped)
            }
            .frame(height: min(height, 3), alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: max(min(height, 3), 2))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(Int((clamped * 100).rounded())) percent")
    }
}

/// Kept for older screens: now a serif percentage over a hairline progress rule. No rings.
struct ProgressRing: View {
    @Environment(\.theme) private var theme
    var progress: Double
    var lineWidth: CGFloat = 8
    var size: CGFloat = 64
    var tint: Color?
    var label: String = "Completion"

    var body: some View {
        let clamped = min(max(progress.isFinite ? progress : 0, 0), 1)
        VStack(alignment: .leading, spacing: 4) {
            Text("\(Int((clamped * 100).rounded()))%")
                .font(theme.font(.numeral(max(size * 0.34, 14))))
                .monospacedDigit()
                .foregroundStyle(theme.ink)
            ProgressBar(progress: clamped, tint: tint, label: label)
        }
        .frame(width: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(Int((clamped * 100).rounded())) percent")
    }
}

/// Large editorial numerals for money and progress.
struct BigNumber: View {
    @Environment(\.theme) private var theme
    var value: String
    var caption: String
    var size: CGFloat = 44
    var tint: Color?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(theme.font(.numeral(size)))
                .monospacedDigit()
                .foregroundStyle(tint ?? theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            Text(caption)
                .font(theme.font(.micro))
                .foregroundStyle(theme.inkSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption): \(value)")
    }
}

// MARK: - Buttons

/// Rectangular, 2 points of radius at most, 13 pt medium, with an arrow after the label.
struct EditorialButtonStyle: ButtonStyle {
    enum Kind { case accent, ink, tan }
    var kind: Kind = .accent
    var arrow = true

    func makeBody(configuration: Configuration) -> some View {
        EditorialButtonBody(configuration: configuration, kind: kind, arrow: arrow)
    }
}

private struct EditorialButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: EditorialButtonStyle.Kind
    let arrow: Bool
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 8) {
            configuration.label
            if arrow { Text("→").accessibilityHidden(true) }
        }
        .font(theme.font(.button))
        .padding(.horizontal, theme.space(2.25))
        .padding(.vertical, theme.space(1.25))
        .foregroundStyle(foreground)
        .background(RoundedRectangle(cornerRadius: theme.buttonRadius).fill(fill))
        .opacity(isEnabled ? 1 : 0.45)
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
    }

    private var foreground: Color {
        switch kind {
        case .accent: theme.onAccent
        case .ink: theme.background
        case .tan: theme.onGold
        }
    }

    private var fill: Color {
        let pressed = configuration.isPressed
        switch kind {
        case .accent: return pressed ? theme.accentPressed : (isHovering ? theme.accentHover : theme.accent)
        case .ink: return theme.ink.opacity(pressed ? 0.85 : (isHovering ? 0.92 : 1))
        case .tan: return pressed ? theme.gold : theme.goldButton.opacity(isHovering ? 0.92 : 1)
        }
    }
}

/// The primary action: an accent rectangle. Arrow off by default for dialogs.
struct AccentButtonStyle: ButtonStyle {
    var arrow = false
    func makeBody(configuration: Configuration) -> some View {
        EditorialButtonStyle(kind: .accent, arrow: arrow).makeBody(configuration: configuration)
    }
}

/// A quiet text link: secondary ink, underlined on hover.
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        QuietButtonBody(configuration: configuration)
    }
}

private struct QuietButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.theme) private var theme
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .font(theme.font(.button))
            .foregroundStyle(configuration.isPressed ? theme.ink : theme.inkSecondary)
            .underline(isHovering)
            .padding(.vertical, theme.space(0.5))
            .contentShape(Rectangle())
            .onHover { isHovering = $0 }
    }
}

/// A hairline-bordered rectangular button for secondary actions inside pages.
struct OutlineButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.font(.button))
            .foregroundStyle(theme.ink)
            .padding(.horizontal, theme.space(1.5))
            .padding(.vertical, theme.space(0.75))
            .background(RoundedRectangle(cornerRadius: theme.buttonRadius).fill(configuration.isPressed ? theme.surface : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: theme.buttonRadius).strokeBorder(theme.hairlineStrong, lineWidth: theme.hairlineWidth))
            .contentShape(Rectangle())
    }
}

// MARK: - Empty states and notices

/// A calm empty state: one serif line and one helper line, no icon.
struct EmptyHint: View {
    @Environment(\.theme) private var theme
    var symbol: String = ""
    var title: String
    var message: String

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(0.75)) {
            Text(title)
                .font(theme.italic(.sectionTitle))
                .foregroundStyle(theme.ink)
            Text(message)
                .font(theme.font(.helper))
                .foregroundStyle(theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, theme.space(2))
        .accessibilityElement(children: .combine)
    }
}

/// A single line between hairlines, with an optional quiet action.
struct NoticeBanner: View {
    @Environment(\.theme) private var theme
    var symbol: String = ""
    var text: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: theme.space(1.5)) {
                Text(text)
                    .font(theme.font(.helper))
                    .foregroundStyle(theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if let actionTitle, let action {
                    Button(actionTitle, action: action).buttonStyle(QuietButtonStyle())
                }
            }
            .padding(.vertical, theme.space(1))
            Hairline()
        }
        .accessibilityElement(children: .contain)
    }
}

/// "All changes saved ✓", fading in after each save.
struct SavedIndicator: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var text: String = "All changes saved"
    var visible = true

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark")
                .font(theme.font(.printSans(9, .semibold)))
                .accessibilityHidden(true)
            Text(text).font(theme.font(.micro))
        }
        .foregroundStyle(theme.inkSecondary)
        .opacity(visible ? 1 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: visible)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityIdentifier("saved-indicator")
    }
}

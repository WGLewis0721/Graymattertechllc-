import SwiftUI
import YearOSCore

// MARK: - Cards

struct CardModifier: ViewModifier {
    @Environment(\.theme) private var theme
    var padding: CGFloat?
    var fill: Bool = true

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
        content
            .padding(padding ?? theme.space(2))
            .background {
                if fill && theme.cardStyle != .flat {
                    shape.fill(theme.surface)
                }
            }
            .overlay {
                if theme.cardStyle != .filled && theme.borderWidth > 0 {
                    shape.strokeBorder(theme.hairline, lineWidth: theme.borderWidth)
                }
            }
    }
}

extension View {
    /// A themed card: surface fill, hairline border and the theme's corner radius.
    func card(padding: CGFloat? = nil, fill: Bool = true) -> some View {
        modifier(CardModifier(padding: padding, fill: fill))
    }
}

// MARK: - Headings

/// Editorial section heading: a small uppercase label over a large serif title.
struct SectionHeading: View {
    @Environment(\.theme) private var theme
    var eyebrow: String?
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(0.5)) {
            if let eyebrow {
                Text(eyebrow)
                    .font(theme.font(.label))
                    .textCase(theme.uppercaseLabels ? .uppercase : nil)
                    .tracking(theme.uppercaseLabels ? 1.2 : 0)
                    .foregroundStyle(theme.accent)
            }
            HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
                Text(title)
                    .font(theme.font(.display))
                    .foregroundStyle(theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if !theme.spec.decorations.headerEmoji.isEmpty {
                    Text(theme.spec.decorations.headerEmoji)
                        .font(.system(size: 24))
                        .accessibilityHidden(true)
                }
            }
            if let subtitle {
                Text(subtitle)
                    .font(theme.font(.body))
                    .foregroundStyle(theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A small uppercase label used above groups of content.
struct GroupLabel: View {
    @Environment(\.theme) private var theme
    var text: String
    var trailing: String?

    var body: some View {
        HStack {
            Text(text)
                .font(theme.font(.label))
                .textCase(theme.uppercaseLabels ? .uppercase : nil)
                .tracking(theme.uppercaseLabels ? 1 : 0)
                .foregroundStyle(theme.inkSecondary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
                    .monospacedDigit()
            }
        }
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Life areas

/// The area's color as a dot, always beside its symbol or name so color is never the only signal.
struct AreaDot: View {
    @Environment(\.theme) private var theme
    var area: LifeArea
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(theme.color(area))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct AreaBadge: View {
    @Environment(\.theme) private var theme
    var area: LifeArea
    var showsName: Bool = true

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: theme.symbol(area))
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(theme.color(area))
            if showsName {
                Text(area.displayName)
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Capsule().fill(theme.color(area).opacity(theme.isDark ? 0.22 : 0.12)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(area.displayName) area")
    }
}

struct AreaPicker: View {
    @Binding var area: LifeArea
    var label: String = "Life area"

    var body: some View {
        Picker(label, selection: $area) {
            ForEach(LifeArea.allCases) { a in
                Label(a.displayName, systemImage: a.defaultSymbol).tag(a)
            }
        }
    }
}

// MARK: - Progress

struct ProgressRing: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    var lineWidth: CGFloat = 8
    var size: CGFloat = 64
    var tint: Color?
    var label: String = "Completion"

    var body: some View {
        let clamped = min(max(progress.isFinite ? progress : 0, 0), 1)
        ZStack {
            Circle().stroke(theme.hairline, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(tint ?? theme.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: clamped)
            Text("\(Int((clamped * 100).rounded()))%")
                .font(theme.font(.numeral(size * 0.26)))
                .monospacedDigit()
                .foregroundStyle(theme.ink)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(Int((clamped * 100).rounded())) percent")
    }
}

struct ProgressBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    var tint: Color?
    var height: CGFloat = 6
    var label: String = "Progress"

    var body: some View {
        let clamped = min(max(progress.isFinite ? progress : 0, 0), 1)
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.hairline)
                Capsule()
                    .fill(tint ?? theme.accent)
                    .frame(width: max(clamped > 0 ? height : 0, geo.size.width * clamped))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: clamped)
            }
        }
        .frame(height: height)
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
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(theme.font(.numeral(size)))
                .monospacedDigit()
                .foregroundStyle(tint ?? theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            Text(caption)
                .font(theme.font(.label))
                .textCase(theme.uppercaseLabels ? .uppercase : nil)
                .foregroundStyle(theme.inkSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption): \(value)")
    }
}

// MARK: - Buttons

struct AccentButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.font(.headline))
            .padding(.horizontal, theme.space(2))
            .padding(.vertical, theme.space(1))
            .foregroundStyle(theme.onAccent)
            .background(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 10), style: .continuous)
                    .fill(theme.accent.opacity(configuration.isPressed ? 0.8 : 1))
            )
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(Rectangle())
    }
}

struct QuietButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.font(.callout))
            .padding(.horizontal, theme.space(1.5))
            .padding(.vertical, theme.space(0.75))
            .foregroundStyle(theme.ink)
            .background(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 8), style: .continuous)
                    .fill(theme.surfaceSecondary.opacity(configuration.isPressed ? 0.6 : 1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 8), style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )
            .contentShape(Rectangle())
    }
}

// MARK: - Empty states and banners

struct EmptyHint: View {
    @Environment(\.theme) private var theme
    var symbol: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: theme.space(1)) {
            Image(systemName: symbol)
                .font(.system(size: 28))
                .foregroundStyle(theme.accent)
                .accessibilityHidden(true)
            Text(title).font(theme.font(.headline))
            Text(message)
                .font(theme.font(.callout))
                .foregroundStyle(theme.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(theme.space(3))
        .accessibilityElement(children: .combine)
    }
}

struct NoticeBanner: View {
    @Environment(\.theme) private var theme
    var symbol: String = "info.circle"
    var text: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: theme.space(1)) {
            Image(systemName: symbol).foregroundStyle(theme.accent).accessibilityHidden(true)
            Text(text)
                .font(theme.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let actionTitle, let action {
                Button(actionTitle, action: action).buttonStyle(QuietButtonStyle())
            }
        }
        .card(padding: theme.space(1.5))
        .accessibilityElement(children: .contain)
    }
}

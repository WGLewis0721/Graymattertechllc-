import SwiftUI
import YearOSCore

// MARK: - Checkbox

/// A 14-point square: a 1-point ink stroke, sharp corners, and an accent fill
/// with a cream check that draws in when done. Never a circle.
struct SquareCheckbox: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var isOn: Bool
    var size: CGFloat = 14

    var body: some View {
        ZStack {
            Rectangle()
                .fill(isOn ? theme.accent : Color.clear)
            Rectangle()
                .strokeBorder(isOn ? theme.accent : theme.ink, lineWidth: 1)
            CheckShape()
                .trim(from: 0, to: isOn ? 1 : 0)
                .stroke(theme.onAccent, style: StrokeStyle(lineWidth: 1.6, lineCap: .square, lineJoin: .miter))
                .padding(size * 0.22)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: isOn)
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isOn)
        .accessibilityHidden(true)
    }
}

/// The check mark's path, drawn left to right so `trim` animates it in.
struct CheckShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.05))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY - rect.height * 0.05))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.08))
        return p
    }
}

/// The checkbox used for actions, objectives, priorities and goals.
struct CheckButton: View {
    var isOn: Bool
    var title: String
    var tint: Color?
    var size: CGFloat = 14
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            SquareCheckbox(isOn: isOn, size: min(max(size, 12), 18))
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOn ? "Mark “\(title)” not done" : "Mark “\(title)” done")
        .accessibilityValue(isOn ? "Done" : "Not done")
        .accessibilityIdentifier("check-\(title)")
        .help(isOn ? "Mark not done" : "Mark done")
    }
}

// MARK: - Paper inputs

/// The paper underline every input sits on: strong hairline, accent when focused.
struct PaperUnderline: ViewModifier {
    @Environment(\.theme) private var theme
    var focused: Bool

    func body(content: Content) -> some View {
        content
            .padding(.bottom, theme.space(0.75))
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(focused ? theme.accent : theme.hairlineStrong)
                    .frame(height: focused ? 1.5 : 1)
            }
    }
}

extension View {
    func paperUnderline(focused: Bool) -> some View { modifier(PaperUnderline(focused: focused)) }
}

/// A one-line field that adds an item on Return and clears itself.
struct InlineAddField: View {
    @Environment(\.theme) private var theme
    var placeholder: String
    var identifier: String = "inline-add"
    var onSubmit: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: theme.space(1)) {
            Text("+")
                .font(theme.font(.answer))
                .foregroundStyle(theme.accent)
                .accessibilityHidden(true)
            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(theme.inkTertiary))
                .textFieldStyle(.plain)
                .font(theme.font(.body))
                .focused($focused)
                .onSubmit(submit)
                .accessibilityIdentifier(identifier)
                .accessibilityLabel(placeholder)
        }
        .padding(.vertical, theme.space(0.75))
        .paperUnderline(focused: focused)
    }

    private func submit() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        onSubmit(value)
        text = ""
        focused = true
    }
}

/// A multi-line text field on paper: no box, no fill, a hairline underline.
/// Edits write straight to the binding, which autosaves.
struct EditorialTextField: View {
    @Environment(\.theme) private var theme
    var label: String
    @Binding var text: String
    var placeholder: String = ""
    var role: ResolvedTheme.FontRole = .body
    var minLines: Int = 1
    var showsLabel = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(0.5)) {
            if showsLabel { QuietLabel(text: label) }
            TextField(label, text: $text, prompt: Text(placeholder).foregroundStyle(theme.inkTertiary), axis: .vertical)
                .textFieldStyle(.plain)
                .font(theme.font(role))
                .lineLimit(minLines...)
                .focused($focused)
                .paperUnderline(focused: focused)
                .accessibilityLabel(label)
        }
    }
}

/// A Decimal amount field. Money is edited as a plain number and shown with
/// the plan's currency code beside it, right-aligned in tabular figures.
struct MoneyField: View {
    @Environment(\.theme) private var theme
    var label: String
    @Binding var value: Decimal
    var currencyCode: String
    var width: CGFloat = 110
    var identifier: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(Formatters.currencySymbol(currencyCode))
                .font(theme.font(.callout))
                .foregroundStyle(theme.inkSecondary)
                .accessibilityHidden(true)
            TextField(label, value: $value, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.plain)
                .font(theme.font(.body))
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focused)
                .frame(width: width)
                .paperUnderline(focused: focused)
                .accessibilityLabel("\(label), \(currencyCode)")
                .accessibilityIdentifier(identifier)
        }
    }
}

/// A Double field for goal metrics.
struct NumberField: View {
    @Environment(\.theme) private var theme
    var label: String
    @Binding var value: Double
    var width: CGFloat = 90
    @FocusState private var focused: Bool

    var body: some View {
        TextField(label, value: $value, format: .number.precision(.fractionLength(0...2)))
            .textFieldStyle(.plain)
            .font(theme.font(.body))
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .focused($focused)
            .frame(width: width)
            .paperUnderline(focused: focused)
            .accessibilityLabel(label)
    }
}

/// Edits an optional Double (such as a goal's target) with a plain field.
struct OptionalNumberField: View {
    @Environment(\.theme) private var theme
    var label: String
    @Binding var value: Double?
    var width: CGFloat = 90
    @FocusState private var focused: Bool

    var body: some View {
        TextField(label, value: Binding(
            get: { value ?? 0 },
            set: { value = $0 == 0 ? nil : $0 }
        ), format: .number.precision(.fractionLength(0...2)))
        .textFieldStyle(.plain)
        .font(theme.font(.body))
        .multilineTextAlignment(.trailing)
        .monospacedDigit()
        .focused($focused)
        .frame(width: width)
        .paperUnderline(focused: focused)
        .accessibilityLabel(label)
    }
}

/// "Saved · edited 3 minutes ago", for autosaved pages.
struct EditedStamp: View {
    @Environment(\.theme) private var theme
    var date: Date

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark")
                .accessibilityHidden(true)
            Text("Saved · edited \(date, style: .relative) ago")
        }
        .font(theme.font(.micro))
        .foregroundStyle(theme.inkSecondary)
    }
}

struct MonthPicker: View {
    var label: String
    @Binding var month: Int

    var body: some View {
        Picker(label, selection: $month) {
            ForEach(1...12, id: \.self) { m in
                Text(PlanCalendar.monthName(m)).tag(m)
            }
        }
    }
}

import SwiftUI
import YearOSCore

/// The themed checkbox used for actions, objectives and priorities.
struct CheckButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var isOn: Bool
    var title: String
    var tint: Color?
    var size: CGFloat = 18
    var action: () -> Void

    var body: some View {
        let symbols = theme.spec.decorations.checkboxStyle.symbols
        Button(action: action) {
            Image(systemName: isOn ? symbols.on : symbols.off)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(isOn ? (tint ?? theme.accent) : theme.inkSecondary)
                .scaleEffect(isOn && !reduceMotion ? 1.0 : 0.96)
                .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.55), value: isOn)
                .frame(width: size + 8, height: size + 8)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOn ? "Mark “\(title)” not done" : "Mark “\(title)” done")
        .accessibilityValue(isOn ? "Done" : "Not done")
        .accessibilityIdentifier("check-\(title)")
        .help(isOn ? "Mark not done" : "Mark done")
    }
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
            Image(systemName: "plus.circle.fill")
                .foregroundStyle(theme.accent)
                .accessibilityHidden(true)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(theme.font(.body))
                .focused($focused)
                .onSubmit(submit)
                .accessibilityIdentifier(identifier)
                .accessibilityLabel(placeholder)
        }
        .padding(.horizontal, theme.space(1.5))
        .padding(.vertical, theme.space(1))
        .background(
            RoundedRectangle(cornerRadius: min(theme.cornerRadius, 10), style: .continuous)
                .fill(theme.surfaceSecondary)
        )
        .overlay(
            RoundedRectangle(cornerRadius: min(theme.cornerRadius, 10), style: .continuous)
                .strokeBorder(focused ? theme.accent : theme.hairline, lineWidth: 1)
        )
    }

    private func submit() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        onSubmit(value)
        text = ""
        focused = true
    }
}

/// A multi-line text field styled for editorial pages. Edits write straight
/// to the binding, which autosaves.
struct EditorialTextField: View {
    @Environment(\.theme) private var theme
    var label: String
    @Binding var text: String
    var placeholder: String = ""
    var role: ResolvedTheme.FontRole = .body
    var minLines: Int = 1

    var body: some View {
        TextField(label, text: $text, prompt: Text(placeholder).foregroundStyle(theme.inkSecondary.opacity(0.7)), axis: .vertical)
            .textFieldStyle(.plain)
            .font(theme.font(role))
            .lineLimit(minLines...)
            .padding(theme.space(1.25))
            .background(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 10), style: .continuous)
                    .fill(theme.surfaceSecondary.opacity(0.6))
            )
            .accessibilityLabel(label)
    }
}

/// A Decimal amount field. Money is edited as a plain number and shown with
/// the plan's currency code beside it.
struct MoneyField: View {
    @Environment(\.theme) private var theme
    var label: String
    @Binding var value: Decimal
    var currencyCode: String
    var width: CGFloat = 110
    var identifier: String = ""

    var body: some View {
        HStack(spacing: 4) {
            Text(Formatters.currencySymbol(currencyCode))
                .font(theme.font(.callout))
                .foregroundStyle(theme.inkSecondary)
                .accessibilityHidden(true)
            TextField(label, value: $value, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: width)
                .accessibilityLabel("\(label), \(currencyCode)")
                .accessibilityIdentifier(identifier)
        }
    }
}

/// A Double field for goal metrics.
struct NumberField: View {
    var label: String
    @Binding var value: Double
    var width: CGFloat = 90

    var body: some View {
        TextField(label, value: $value, format: .number.precision(.fractionLength(0...2)))
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .frame(width: width)
            .accessibilityLabel(label)
    }
}

/// Edits an optional Double (such as a goal's target) with a plain field.
struct OptionalNumberField: View {
    var label: String
    @Binding var value: Double?
    var width: CGFloat = 90

    var body: some View {
        TextField(label, value: Binding(
            get: { value ?? 0 },
            set: { value = $0 == 0 ? nil : $0 }
        ), format: .number.precision(.fractionLength(0...2)))
        .textFieldStyle(.roundedBorder)
        .multilineTextAlignment(.trailing)
        .monospacedDigit()
        .frame(width: width)
        .accessibilityLabel(label)
    }
}

/// "Edited 3 minutes ago", for autosaved pages.
struct EditedStamp: View {
    @Environment(\.theme) private var theme
    var date: Date

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.icloud")
                .accessibilityHidden(true)
            Text("Saved · edited ") + Text(date, style: .relative) + Text(" ago")
        }
        .font(theme.font(.caption))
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

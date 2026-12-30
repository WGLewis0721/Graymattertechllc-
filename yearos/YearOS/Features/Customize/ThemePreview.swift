import SwiftUI
import YearOSCore

/// A miniature Today screen that shows every part of the theme at once.
struct ThemePreview: View {
    @Environment(\.theme) private var theme
    @State private var checked: Set<Int> = [0]
    @State private var burst = 0

    private let rows: [(String, LifeArea, String)] = [
        ("Morning strength session", .body, "7:00 AM · 45 min"),
        ("Send two client pitches", .business, "10:00 AM · 30 min"),
        ("Read 20 pages", .brain, "25 min"),
        ("Move $50 to savings", .bank, "5 min"),
        ("Ten minutes of quiet", .being, "10 min")
    ]

    var body: some View {
        ZStack {
            DecoratedBackground(section: .today)
            VStack(alignment: .leading, spacing: theme.space(2)) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(theme.spec.copy.greeting.isEmpty ? "Good morning" : theme.spec.copy.greeting)
                            .font(theme.font(.label))
                            .textCase(theme.uppercaseLabels ? .uppercase : nil)
                            .tracking(1.2)
                            .foregroundStyle(theme.accent)
                        HStack {
                            Text("Monday, January 4").font(theme.font(.display))
                            if !theme.spec.decorations.headerEmoji.isEmpty { Text(theme.spec.decorations.headerEmoji).font(theme.font(.sectionTitle)) }
                        }
                        if !theme.spec.copy.tagline.isEmpty {
                            Text(theme.spec.copy.tagline).font(theme.font(.callout).italic()).foregroundStyle(theme.inkSecondary)
                        }
                    }
                    Spacer()
                    ProgressRing(progress: Double(checked.count) / Double(rows.count), size: 64)
                }
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    GroupLabel(text: "This week's priority")
                    HStack {
                        AreaBadge(area: .business)
                        Text("Launch the studio website").font(theme.font(.headline))
                        Spacer()
                        ProgressBar(progress: 0.6, tint: theme.color(.business), height: 4).frame(width: 80)
                    }
                }
                .card()
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        HStack(spacing: theme.space(1)) {
                            CheckButton(isOn: checked.contains(index), title: row.0, tint: theme.color(row.1)) {
                                if checked.contains(index) { checked.remove(index) } else { checked.insert(index); burst += 1 }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.0)
                                    .font(theme.font(.body))
                                    .strikethrough(checked.contains(index), color: theme.inkSecondary)
                                HStack {
                                    AreaBadge(area: row.1)
                                    Text(row.2).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                                }
                            }
                        }
                    }
                }
                .card()
                HStack {
                    Button("Primary button") {}.buttonStyle(AccentButtonStyle())
                    Button("Quiet button") {}.buttonStyle(QuietButtonStyle())
                    Spacer()
                    BigNumber(value: "$6,420", caption: "Dream life / month", size: 26, tint: theme.accent)
                }
            }
            .padding(theme.space(2.5))
            CelebrationBurst(trigger: burst)
        }
        .foregroundStyle(theme.ink)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Theme preview")
    }
}

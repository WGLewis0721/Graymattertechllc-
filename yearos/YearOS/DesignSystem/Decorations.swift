import SwiftUI
import YearOSCore

/// The section background: theme color, optional pattern and stickers.
/// Purely decorative: it never takes clicks and VoiceOver skips it.
struct DecoratedBackground: View {
    @Environment(\.theme) private var theme
    var section: AppSectionID

    var body: some View {
        ZStack {
            theme.background
            if theme.spec.decorations.pattern != .none, theme.spec.decorations.patternOpacity > 0 {
                PatternLayer(pattern: theme.spec.decorations.pattern,
                             color: theme.patternColor,
                             scale: theme.spec.decorations.patternScale)
                    .opacity(theme.spec.decorations.patternOpacity)
            }
            StickerLayer(section: section)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A repeating pattern drawn with Canvas.
struct PatternLayer: View {
    var pattern: PatternChoice
    var color: Color
    var scale: Double

    var body: some View {
        let pattern = self.pattern
        let color = self.color
        let scale = self.scale
        return Canvas { context, size in
            let step = CGFloat(28 * min(max(scale, 0.5), 3))
            switch pattern {
            case .none:
                return
            case .dots:
                var y: CGFloat = step / 2
                var row = 0
                while y < size.height + step {
                    var x: CGFloat = row % 2 == 0 ? step / 2 : step
                    while x < size.width + step {
                        let r = step * 0.09
                        context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color))
                        x += step
                    }
                    y += step
                    row += 1
                }
            case .grid:
                var path = Path()
                var x: CGFloat = 0
                while x < size.width { path.move(to: CGPoint(x: x, y: 0)); path.addLine(to: CGPoint(x: x, y: size.height)); x += step }
                var y: CGFloat = 0
                while y < size.height { path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width, y: y)); y += step }
                context.stroke(path, with: .color(color), lineWidth: 0.6)
            case .lines:
                var path = Path()
                var y: CGFloat = step
                while y < size.height { path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width, y: y)); y += step }
                context.stroke(path, with: .color(color), lineWidth: 0.8)
            case .checkers:
                var y: CGFloat = 0
                var row = 0
                while y < size.height {
                    var x: CGFloat = row % 2 == 0 ? 0 : step
                    while x < size.width {
                        context.fill(Path(CGRect(x: x, y: y, width: step, height: step)), with: .color(color))
                        x += step * 2
                    }
                    y += step
                    row += 1
                }
            case .waves:
                var y: CGFloat = step
                while y < size.height + step {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    var x: CGFloat = 0
                    while x < size.width + step {
                        path.addQuadCurve(to: CGPoint(x: x + step, y: y),
                                          control: CGPoint(x: x + step / 2, y: y - step * 0.35))
                        x += step
                    }
                    context.stroke(path, with: .color(color), lineWidth: 1)
                    y += step
                }
            case .hearts, .stars, .sparkles, .flowers:
                guard let symbol = context.resolveSymbol(id: 0) else { return }
                var y: CGFloat = step
                var row = 0
                while y < size.height + step {
                    var x: CGFloat = row % 2 == 0 ? step : step * 1.75
                    while x < size.width + step {
                        context.draw(symbol, at: CGPoint(x: x, y: y))
                        x += step * 1.6
                    }
                    y += step * 1.4
                    row += 1
                }
            }
        } symbols: {
            Image(systemName: PatternLayer.symbolName(pattern))
                .font(.system(size: CGFloat(11 * min(max(scale, 0.5), 3))))
                .foregroundStyle(color)
                .tag(0)
        }
    }

    private static func symbolName(_ pattern: PatternChoice) -> String {
        switch pattern {
        case .hearts: "heart.fill"
        case .stars: "star.fill"
        case .sparkles: "sparkle"
        case .flowers: "camera.macro"
        default: "circle.fill"
        }
    }
}

/// Stickers from the theme, pinned to the corners and edges of a section.
struct StickerLayer: View {
    @Environment(\.theme) private var theme
    var section: AppSectionID

    var body: some View {
        let stickers = theme.spec.decorations.stickers.filter { $0.appears(in: section.rawValue) }
        ZStack {
            ForEach(stickers) { sticker in
                StickerView(sticker: sticker)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment(sticker.placement))
                    .padding(theme.space(2))
            }
        }
    }

    private func alignment(_ p: StickerPlacement) -> Alignment {
        switch p {
        case .topLeading: .topLeading
        case .top: .top
        case .topTrailing: .topTrailing
        case .bottomLeading: .bottomLeading
        case .bottom: .bottom
        case .bottomTrailing: .bottomTrailing
        }
    }
}

struct StickerView: View {
    @Environment(\.theme) private var theme
    var sticker: ThemeSticker

    var body: some View {
        Group {
            if let name = sticker.symbolName {
                Image(systemName: name)
                    .font(.system(size: CGFloat(sticker.size)))
                    .foregroundStyle(sticker.color.isEmpty ? theme.accent : Color(hex: sticker.color))
            } else {
                Text(sticker.content)
                    .font(.system(size: CGFloat(sticker.size)))
            }
        }
        .rotationEffect(.degrees(sticker.rotation))
        .opacity(sticker.opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A short burst when an action is checked off. Skipped when Reduce Motion is on.
struct CelebrationBurst: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var trigger: Int
    @State private var particles: [Particle] = []

    struct Particle: Identifiable {
        let id = UUID()
        var symbol: String
        var x: CGFloat
        var drift: CGFloat
        var rotation: Double
        var color: Color
        var size: CGFloat
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(particles) { p in
                    ParticleView(particle: p, height: geo.size.height)
                        .position(x: geo.size.width * p.x, y: geo.size.height * 0.85)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) {
            fire()
        }
    }

    private func fire() {
        let style = theme.spec.decorations.celebration
        guard !reduceMotion, style != .none else { return }
        let symbols: [String]
        switch style {
        case .confetti: symbols = ["square.fill", "rectangle.fill", "triangle.fill", "diamond.fill"]
        case .hearts: symbols = ["heart.fill"]
        case .sparkles: symbols = ["sparkle", "sparkles"]
        case .stars: symbols = ["star.fill"]
        case .flowers: symbols = ["camera.macro", "leaf.fill"]
        case .none: symbols = []
        }
        let colors = [theme.accent] + LifeArea.allCases.map { theme.color($0) }
        let batch = (0..<18).map { _ in
            Particle(symbol: symbols.randomElement() ?? "square.fill",
                     x: CGFloat.random(in: 0.2...0.8),
                     drift: CGFloat.random(in: -120...120),
                     rotation: Double.random(in: -180...180),
                     color: colors.randomElement() ?? theme.accent,
                     size: CGFloat.random(in: 8...16))
        }
        particles = batch
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1100))
            if particles.first?.id == batch.first?.id { particles = [] }
        }
    }
}

private struct ParticleView: View {
    var particle: CelebrationBurst.Particle
    var height: CGFloat
    @State private var launched = false

    var body: some View {
        Image(systemName: particle.symbol)
            .font(.system(size: particle.size))
            .foregroundStyle(particle.color)
            .rotationEffect(.degrees(launched ? particle.rotation : 0))
            .offset(x: launched ? particle.drift : 0, y: launched ? -height * 0.6 : 0)
            .opacity(launched ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 1.0)) { launched = true }
            }
    }
}

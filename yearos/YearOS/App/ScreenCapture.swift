import AppKit
import SwiftData
import SwiftUI
import YearOSCore

/// Renders named screens into 1440 × 900 PNGs for design reviews and the README.
///
/// Launch with `-uiTesting -seedDemo -captureScreens`. Each screen is drawn in
/// its own offscreen window in light and dark, written to the app's temporary
/// folder under `YearOS-Captures`, and the app quits when `done.txt` appears.
/// Nothing here runs in normal use.
@MainActor
enum ScreenCapture {
    static let size = NSSize(width: 1440, height: 900)

    static var folder: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("YearOS-Captures", isDirectory: true)
    }

    static func run(environment: AppEnvironment) async {
        try? await Task.sleep(for: .seconds(2))
        let folder = folder
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var log: [String] = []
        for shot in CaptureShots.all(environment: environment) {
            for dark in shot.appearances {
                let name = "\(shot.name)-\(dark ? "dark" : "light")"
                let ok = await render(shot, dark: dark, environment: environment, to: folder.appendingPathComponent(name + ".png"))
                log.append("\(ok ? "ok" : "FAILED") \(name)")
            }
        }
        log.append(contentsOf: notes)
        log.append("done")
        try? log.joined(separator: "\n").write(to: folder.appendingPathComponent("done.txt"), atomically: true, encoding: .utf8)
        NSApp.terminate(nil)
    }

    /// Layout notes for each capture, written into done.txt.
    private static var notes: [String] = []

    private static func render(_ shot: CaptureShot, dark: Bool, environment: AppEnvironment, to url: URL) async -> Bool {
        let coordinator = WindowCoordinator()
        let content = shot.view(coordinator)
            .frame(width: size.width, height: size.height, alignment: .top)
            .themed(environment.themeStore.current)
            .environment(coordinator)
            .environment(environment)
            .modelContainer(environment.container)
            .defaultAppStorage(Prefs.store)
            .environment(\.colorScheme, dark ? .dark : .light)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let host = NSHostingView(rootView: AnyView(content))
        host.frame = NSRect(origin: .zero, size: size)
        window.contentView = host
        window.setFrame(NSRect(origin: .zero, size: size), display: true)
        window.orderFrontRegardless()

        try? await Task.sleep(for: .milliseconds(800))
        shot.afterAppear(coordinator)
        try? await Task.sleep(for: .milliseconds(1800))

        host.layoutSubtreeIfNeeded()
        host.display()
        let insets = host.safeAreaInsets
        notes.append("\(shot.name) dark=\(dark) bounds=\(host.bounds.size) fitting=\(host.fittingSize) safeArea=(\(insets.top), \(insets.left), \(insets.bottom), \(insets.right)) window=\(window.frame)")
        var written = false
        if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: rep)
            if let data = rep.representation(using: .png, properties: [:]) {
                written = (try? data.write(to: url)) != nil
            }
        }
        window.orderOut(nil)
        window.contentView = nil
        window.close()
        return written
    }
}

/// One screen to capture.
struct CaptureShot {
    var name: String
    var appearances: [Bool] = [false, true]
    var view: @MainActor (WindowCoordinator) -> AnyView
    /// Runs once the screen is on display, for state that its own `onAppear` would reset.
    var afterAppear: @MainActor (WindowCoordinator) -> Void = { _ in }
}

@MainActor
enum CaptureHelpers {
    static func demoPlan(_ environment: AppEnvironment) -> YearPlan? {
        let plans = (try? environment.container.mainContext.fetch(FetchDescriptor<YearPlan>())) ?? []
        return plans.first(where: \.isDemo) ?? plans.first(where: \.isOnboarded) ?? plans.first
    }

    static func allPlans(_ environment: AppEnvironment) -> [YearPlan] {
        (try? environment.container.mainContext.fetch(FetchDescriptor<YearPlan>(sortBy: [SortDescriptor(\.year)]))) ?? []
    }

    /// A fresh draft plan paused on the given onboarding step.
    static func draftPlan(_ environment: AppEnvironment, step: Int) -> YearPlan {
        let context = environment.container.mainContext
        let plan = PlanBuilder.startDraftPlan(year: PlanBuilder.suggestedYear(), carryForward: nil, context: context,
                                              neutralWording: false)
        plan.onboardingStep = step
        try? context.save()
        return plan
    }
}

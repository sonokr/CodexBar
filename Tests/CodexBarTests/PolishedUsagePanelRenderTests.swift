import AppKit
import CodexBarCore
import SwiftUI
import Testing
@testable import CodexBar

/// Offline render proofs: all values are fixtures, with no stores, credentials, or provider requests.
@MainActor
struct PolishedUsagePanelRenderTests {
    @Test
    func `percent updates keep the measured header height`() {
        for reset in [nil, "Resets in 2h 14m", "水曜日の午後11時59分にリセットされます"] {
            let layout = Self.header(percent: "100% left", layoutPercent: "100% left", reset: reset)
            let updated = Self.header(percent: "9% left", layoutPercent: "100% left", reset: reset)
            for width: CGFloat in [216, 256, 304] {
                let layoutSize = Self.size(of: layout, width: width)
                let updatedSize = Self.size(of: updated, width: width)
                #expect(layoutSize.height > 0)
                #expect(abs(layoutSize.height - updatedSize.height) <= 0.5)
            }
        }
    }

    @Test
    func `header preserves used and remaining labels`() {
        for label in ["69% left", "31% used", "残り69%"] {
            let hosting = NSHostingView(rootView: Self.header(
                percent: label, layoutPercent: label, reset: "Resets in 2h")
                .frame(width: 256)
                .environment(\.accessibilityEnabled, true))
            hosting.frame.size = hosting.fittingSize
            hosting.layoutSubtreeIfNeeded()
            let text = Self.accessibilityText(hosting)
            #expect(text.contains(label))
            #expect(text.contains("Weekly"))
            #expect(text.contains("Resets in 2h"))
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["CODEXBAR_POLISHED_SCREENSHOT_DIR"] != nil))
    func `render polished usage panel`() throws {
        guard let path = ProcessInfo.processInfo.environment["CODEXBAR_POLISHED_SCREENSHOT_DIR"] else {
            return
        }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try CodexBarLocalizationOverride.$appLanguage.withValue("en") {
            let proofs: [(String, [UsageMenuCardView.Model], CGFloat)] = [
                ("usage-panel", Self.models(), 344),
                ("layout-proof", [Self.model(
                    provider: .codex, name: "Layout proof", plan: "Sample", color: .primary, metrics: [
                        Self.metric(
                            id: "long-reset", title: "Weekly", percent: 69,
                            reset: "Resets Wednesday, August 14 at 11:59 PM"),
                        Self.metric(
                            id: "mixed", title: "利用限度 Wöchentlich", percent: 69,
                            reset: "Réinitialisation demain à 23:59"),
                    ])], 296),
            ]
            for (stem, models, width) in proofs {
                for dark in [false, true] {
                    let content = VStack(spacing: 0) {
                        ForEach(Array(models.enumerated()), id: \.offset) { index, model in
                            if index > 0 {
                                Divider().padding(.horizontal, UsageMenuCardLayout.horizontalPadding)
                            }
                            OverviewMenuCardRowView(model: model, storageText: nil, width: width)
                                .padding(.vertical, 6)
                        }
                    }
                    .padding(.vertical, 8)
                    .environment(\.locale, Locale(identifier: "en_US_POSIX"))
                    .environment(\.colorScheme, dark ? .dark : .light)
                    .environment(\.displayScale, 2)
                    .background(Color(nsColor: .windowBackgroundColor))
                    let hosting = NSHostingView(rootView: content)
                    hosting.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                    let size = hosting.fittingSize
                    #expect(abs(size.width - width) <= 0.5)
                    #expect(size.height > 0)
                    hosting.frame = CGRect(origin: .zero, size: size)
                    hosting.layoutSubtreeIfNeeded()
                    let bitmap = try #require(NSBitmapImageRep(
                        bitmapDataPlanes: nil,
                        pixelsWide: Int(size.width * 2),
                        pixelsHigh: Int(size.height * 2),
                        bitsPerSample: 8,
                        samplesPerPixel: 4,
                        hasAlpha: true,
                        isPlanar: false,
                        colorSpaceName: .deviceRGB,
                        bytesPerRow: 0,
                        bitsPerPixel: 0))
                    bitmap.size = size
                    let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
                    hosting.displayIgnoringOpacity(hosting.bounds, in: context)
                    let data = try #require(bitmap.representation(using: .png, properties: [:]))
                    try data.write(to: directory.appendingPathComponent("\(stem)-\(dark ? "dark" : "light").png"))
                }
            }
        }
    }

    private static func accessibilityText(_ element: Any, depth: Int = 0) -> String {
        guard depth < 30, let object = element as? NSObject else { return "" }
        let fields = [
            #selector(NSAccessibilityProtocol.accessibilityLabel),
            #selector(NSAccessibilityProtocol.accessibilityValue),
        ].compactMap { selector -> String? in
            guard object.responds(to: selector), let value = object.perform(selector)?.takeUnretainedValue() else {
                return nil
            }
            return String(describing: value)
        }
        let selector = #selector(NSAccessibilityProtocol.accessibilityChildren)
        let children = object.responds(to: selector)
            ? object.perform(selector)?.takeUnretainedValue() as? [Any] ?? []
            : []
        return (fields + children.map { Self.accessibilityText($0, depth: depth + 1) }).joined(separator: "\n")
    }

    private static func header(percent: String, layoutPercent: String, reset: String?) -> some View {
        MetricRowHeader(
            title: "Weekly",
            layoutTitle: "Weekly",
            resetText: reset,
            layoutResetText: reset,
            isHighlighted: false,
            percentText: percent,
            layoutPercentText: layoutPercent)
    }

    private static func size(of view: some View, width: CGFloat) -> CGSize {
        NSHostingController(rootView: view.frame(width: width))
            .sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    private static func models() -> [UsageMenuCardView.Model] {
        [
            self.model(provider: .codex, name: "Codex", plan: "Pro", color: .primary, metrics: [
                self.metric(id: "session", title: "Session", percent: 68, reset: "Resets in 2h 14m"),
                self.metric(id: "weekly", title: "Weekly", percent: 95, reset: "Resets in 6d 18h"),
            ]),
            self.model(
                provider: .claude,
                name: "Claude",
                plan: "Pro",
                color: Color(red: 0.76, green: 0.49, blue: 0.36),
                metrics: [
                    self.metric(id: "session", title: "Session", percent: 42, reset: "Resets in 48m"),
                    self.metric(id: "weekly", title: "Weekly", percent: 73, reset: "Resets in 3d 9h"),
                ]),
            self.model(
                provider: .gemini,
                name: "Gemini",
                plan: "AI Pro",
                color: Color(red: 0.37, green: 0.55, blue: 0.82),
                metrics: [
                    self.metric(id: "session", title: "Session", percent: 86, reset: "Resets in 3h 20m"),
                    self.metric(id: "weekly", title: "Weekly", percent: 91, reset: "Resets in 5d 2h"),
                ]),
            self.model(
                provider: .museai,
                name: "Muse",
                plan: "Power",
                color: Color(red: 0.53, green: 0.48, blue: 0.78),
                metrics: [
                    self.metric(id: "weekly", title: "Weekly", percent: 57, reset: "Resets in 4d 6h"),
                ]),
        ]
    }

    private static func metric(
        id: String,
        title: String,
        percent: Double,
        reset: String) -> UsageMenuCardView.Model.Metric
    {
        .init(
            id: id,
            title: title,
            percent: percent,
            percentStyle: .left,
            resetText: reset,
            detailText: nil,
            detailLeftText: nil,
            detailRightText: nil,
            pacePercent: nil,
            paceOnTop: true)
    }

    private static func model(
        provider: UsageProvider,
        name: String,
        plan: String,
        color: Color,
        metrics: [UsageMenuCardView.Model.Metric]) -> UsageMenuCardView.Model
    {
        .init(
            provider: provider,
            providerName: name,
            email: "",
            subtitleText: "Updated just now",
            subtitleStyle: .info,
            planText: plan,
            metrics: metrics,
            usageNotes: [],
            openAIAPIUsage: nil,
            inlineUsageDashboard: nil,
            creditsText: nil,
            creditsRemaining: nil,
            creditsProgressPercent: nil,
            creditsScaleText: nil,
            creditsHintText: nil,
            creditsHintCopyText: nil,
            providerCost: nil,
            tokenUsage: nil,
            placeholder: nil,
            progressColor: color)
    }
}

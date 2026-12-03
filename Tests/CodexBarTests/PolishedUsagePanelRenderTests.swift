import AppKit
import CodexBarCore
import SwiftUI
import XCTest
@testable import CodexBar

/// Offline render proofs: all values are fixtures, with no stores, credentials, or provider requests.
@MainActor
final class PolishedUsagePanelRenderTests: XCTestCase {
    func test_percentUpdatesKeepMeasuredHeaderHeight() {
        for reset in [nil, "Resets in 2h 14m", "水曜日の午後11時59分にリセットされます"] {
            let layout = Self.header(percent: "100% left", layoutPercent: "100% left", reset: reset)
            let updated = Self.header(percent: "9% left", layoutPercent: "100% left", reset: reset)
            for width: CGFloat in [216, 256, 304] {
                let layoutSize = Self.size(of: layout, width: width)
                let updatedSize = Self.size(of: updated, width: width)
                XCTAssertGreaterThan(layoutSize.height, 0)
                XCTAssertEqual(layoutSize.height, updatedSize.height, accuracy: 0.5)
            }
        }
    }

    func test_headerPreservesUsedAndRemainingLabels() {
        for label in ["69% left", "31% used", "残り69%"] {
            let hosting = NSHostingView(rootView: Self.header(
                percent: label, layoutPercent: label, reset: "Resets in 2h")
                .frame(width: 256)
                .environment(\.accessibilityEnabled, true))
            hosting.frame.size = hosting.fittingSize
            hosting.layoutSubtreeIfNeeded()
            let text = MenuLayoutScreenshotRenderTests.accessibilityText(hosting)
            XCTAssertTrue(text.contains(label), text)
            XCTAssertTrue(text.contains("Weekly"), text)
            XCTAssertTrue(text.contains("Resets in 2h"), text)
        }
    }

    func test_renderPolishedUsagePanel() throws {
        guard let path = ProcessInfo.processInfo.environment["CODEXBAR_POLISHED_SCREENSHOT_DIR"] else {
            throw XCTSkip("Set CODEXBAR_POLISHED_SCREENSHOT_DIR to render the offline panel preview.")
        }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try CodexBarLocalizationOverride.$appLanguage.withValue("en") {
            for dark in [false, true] {
                let models = Self.models()
                let content = VStack(spacing: 0) {
                    ForEach(Array(models.enumerated()), id: \.offset) { index, model in
                        if index > 0 {
                            Divider().padding(.horizontal, UsageMenuCardLayout.horizontalPadding)
                        }
                        OverviewMenuCardRowView(model: model, storageText: nil, width: 344)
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
                XCTAssertEqual(size.width, 344, accuracy: 0.5)
                XCTAssertGreaterThan(size.height, 0)
                hosting.frame = CGRect(origin: .zero, size: size)
                hosting.layoutSubtreeIfNeeded()
                let bitmap = try XCTUnwrap(NSBitmapImageRep(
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
                let context = try XCTUnwrap(NSGraphicsContext(bitmapImageRep: bitmap))
                hosting.displayIgnoringOpacity(hosting.bounds, in: context)
                let data = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                try data.write(to: directory.appendingPathComponent("usage-panel-\(dark ? "dark" : "light").png"))
            }
        }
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

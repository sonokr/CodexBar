import SwiftUI

struct UsageMenuCardHeaderAndUsageSectionView: View {
    let model: UsageMenuCardView.Model
    let layoutModel: UsageMenuCardView.Model
    let bottomPadding: CGFloat
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            UsageMenuCardHeaderSectionView(
                model: self.layoutModel,
                showDivider: true,
                width: self.width)
            UsageMenuCardUsageSectionView(
                model: self.model,
                layoutModel: self.layoutModel,
                showBottomDivider: false,
                bottomPadding: self.bottomPadding,
                width: self.width)
        }
        .frame(width: self.width, alignment: .leading)
    }
}

struct MetricRowHeader: View {
    let title: String
    let layoutTitle: String
    let resetText: String?
    let layoutResetText: String?
    let isHighlighted: Bool
    var percentText: String?
    var layoutPercentText: String?

    var body: some View {
        if let layoutResetText {
            let resolvedResetText = self.resetText ?? layoutResetText
            ViewThatFits(in: .horizontal) {
                self.layoutPreservingHeader(
                    layout: self.horizontalHeader(
                        title: self.layoutTitle,
                        percentText: self.layoutPercentText,
                        resetText: layoutResetText),
                    content: self.horizontalHeader(
                        title: self.title,
                        percentText: self.percentText,
                        resetText: resolvedResetText))
                self.layoutPreservingHeader(
                    layout: self.verticalHeader(
                        title: self.layoutTitle,
                        percentText: self.layoutPercentText,
                        resetText: layoutResetText),
                    content: self.verticalHeader(
                        title: self.title,
                        percentText: self.percentText,
                        resetText: resolvedResetText))
            }
        } else {
            self.layoutPreservingHeader(
                layout: self.horizontalHeader(
                    title: self.layoutTitle,
                    percentText: self.layoutPercentText,
                    resetText: nil),
                content: self.horizontalHeader(
                    title: self.title,
                    percentText: self.percentText,
                    resetText: nil))
        }
    }

    private func horizontalHeader(title: String, percentText: String?, resetText: String?) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                self.titleLabel(title)
                    .fixedSize(horizontal: resetText != nil, vertical: false)
                if let resetText {
                    self.resetLabel(resetText)
                }
            }
            Spacer(minLength: 8)
            self.percentLabel(percentText)
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func verticalHeader(title: String, percentText: String?, resetText: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            self.titleLabel(title)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                self.resetLabel(resetText)
                Spacer(minLength: 8)
                self.percentLabel(percentText)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private func titleLabel(_ title: String) -> some View {
        Text(title)
            .font(.body)
            .fontWeight(.medium)
            .lineLimit(1)
    }

    @ViewBuilder
    private func percentLabel(_ percentText: String?) -> some View {
        if let percentText {
            Text(percentText)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(MenuHighlightStyle.primary(self.isHighlighted))
                .lineLimit(1)
        }
    }

    private func resetLabel(_ resetText: String) -> some View {
        Text(resetText)
            .monospacedDigit()
            .font(.footnote)
            .foregroundStyle(MenuHighlightStyle.secondary(self.isHighlighted))
            .lineLimit(2)
            .multilineTextAlignment(.leading)
    }

    private func layoutPreservingHeader(
        layout: some View,
        content: some View) -> some View
    {
        layout
            .hidden()
            .overlay(alignment: .topLeading) {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .clipped()
    }
}

import CoreGraphics

enum UsageMenuCardLayout {
    static let horizontalPadding: CGFloat = 20
    static let headerOnlyVerticalPadding: CGFloat = 8
    static let headerContentSpacing: CGFloat = 8
    static let sectionTopPadding: CGFloat = 8
    static let usageSectionTopPadding: CGFloat = 12
    static let sectionBottomPadding: CGFloat = 8
    static let headerLineSpacing: CGFloat = 6
    static let headerColumnSpacing: CGFloat = 12

    static var postHeaderDividerContentSpacing: CGFloat {
        // Reproduces Overview's header-bottom + usage-top gap so full cards align.
        sectionBottomPadding + usageSectionTopPadding
    }
}

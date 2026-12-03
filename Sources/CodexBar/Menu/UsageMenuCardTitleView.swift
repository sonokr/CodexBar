import SwiftUI

struct UsageMenuCardTitleView: View {
    let title: String

    var body: some View {
        Text(self.title)
            .font(.system(size: 15, weight: .semibold))
            .lineLimit(1)
            .truncationMode(.tail)
            .layoutPriority(1)
    }
}

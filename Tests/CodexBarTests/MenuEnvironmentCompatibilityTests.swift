import SwiftUI
import Testing
@testable import CodexBar

@MainActor
struct MenuEnvironmentCompatibilityTests {
    @Test
    func `explicit environment entries keep the macro defaults`() {
        let values = EnvironmentValues()

        #expect(values.menuItemHighlighted == false)
        #expect(values.menuCardRefreshMonitor == nil)
        #expect(values.menuUsageBarSelection == nil)
        #expect(values.providerMenuChartSettings == nil)
        #expect(values.providerMenuChartSelection == nil)
        #expect(values.providerCardAction.perform == nil)
    }

    @Test
    func `menu selection binding stays live and separate from chart selection`() {
        let state = Selection()
        var values = EnvironmentValues()
        values.menuUsageBarSelection = Binding(
            get: { state.value },
            set: { state.value = $0 })
        var highlighted = values
        highlighted.menuItemHighlighted = true

        highlighted.menuUsageBarSelection?.wrappedValue = "next-minute"

        #expect(state.value == "next-minute")
        #expect(values.menuUsageBarSelection?.wrappedValue == "next-minute")
        #expect(values.menuItemHighlighted == false)
        #expect(highlighted.menuItemHighlighted)
        #expect(highlighted.providerMenuChartSelection == nil)
    }

    @MainActor
    private final class Selection {
        var value: String?
    }
}

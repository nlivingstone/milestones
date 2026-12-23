import Darwin
import SwiftUI
import WidgetKit

enum WidgetHostBackground {
    static let isAvailable: Bool = {
        let symbols = [
            "$s7SwiftUI19WidgetConfigurationP0C3KitE24preferredBackgroundStyleyQrAD0cgH0OF",
            "$s7SwiftUI19WidgetConfigurationP0C3KitE24preferredBackgroundStyleyQrAD0cgH0OFQOMQ",
            "$s9WidgetKit0A15BackgroundStyleO4bluryA2CmFWC",
            "$s9WidgetKit0A15BackgroundStyleOMa"
        ]
        return symbols.allSatisfy { dlsym(UnsafeMutableRawPointer(bitPattern: -2), $0) != nil }
    }()
}

extension WidgetConfiguration {
    func milestonesHostBackground() -> some WidgetConfiguration {
        MilestonesHostBackgroundConfiguration(content: self)
    }
}

private struct MilestonesHostBackgroundConfiguration<Content: WidgetConfiguration>: WidgetConfiguration {
    nonisolated(unsafe) let content: Content

    var body: Never { fatalError("Primitive widget configuration") }

    nonisolated private var hosted: some WidgetConfiguration {
        // Native Mac widgets such as Shortcuts request host blur so the
        // frosted platter stays in place when the desktop is focused.
        content.preferredBackgroundStyle(.blur)
    }

    nonisolated static func _makeWidgetConfiguration(
        widget: _GraphValue<Self>,
        inputs: _WidgetInputs
    ) -> _WidgetOutputs {
        if WidgetHostBackground.isAvailable {
            return makeHosted(widget: widget, inputs: inputs)
        }
        return Content._makeWidgetConfiguration(widget: widget[\.content], inputs: inputs)
    }

    @inline(never)
    nonisolated private static func makeHosted(
        widget: _GraphValue<Self>,
        inputs: _WidgetInputs
    ) -> _WidgetOutputs {
        func make<Configuration: WidgetConfiguration>(_ value: _GraphValue<Configuration>) -> _WidgetOutputs {
            Configuration._makeWidgetConfiguration(widget: value, inputs: inputs)
        }
        return make(widget[\.hosted])
    }
}

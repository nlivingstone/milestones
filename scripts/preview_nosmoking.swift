import AppKit
import SwiftUI

@main
enum PreviewNoSmoking {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let view = HStack(spacing: 16) {
            iconWell(selected: false)
            iconWell(selected: true)
            MilestoneIconImage(symbol: MilestoneIcon.noSmokingSymbol, size: 12)
                .foregroundStyle(.primary)
            MilestoneIconImage(symbol: MilestoneIcon.noSmokingSymbol, size: 28)
                .foregroundStyle(.primary)
        }
        .padding(20)
        .background(Color(nsColor: .windowBackgroundColor))

        let hosting = NSHostingView(rootView: view)
        hosting.frame = NSRect(x: 0, y: 0, width: 220, height: 80)
        let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.15))

        if let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: URL(fileURLWithPath: "/tmp/nosmoking-preview.png"))
            }
        }
        exit(0)
    }

    @MainActor
    static func iconWell(selected: Bool) -> some View {
        MilestoneIconImage(symbol: MilestoneIcon.noSmokingSymbol, size: 14)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .frame(width: 32, height: 32)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? Color.accentColor : Color.primary.opacity(0.08))
            )
    }
}

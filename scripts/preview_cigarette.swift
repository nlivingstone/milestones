import AppKit
import SwiftUI

@main
enum PreviewCigarette {
    @MainActor
    static func main() {
        let view = HStack(spacing: 16) {
            well(selected: false)
            well(selected: true)
            MilestoneIconImage(symbol: MilestoneIcon.cigaretteSymbol, size: 12)
            MilestoneIconImage(symbol: MilestoneIcon.cigaretteSymbol, size: 28)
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
                try? data.write(to: URL(fileURLWithPath: "/tmp/cigarette-preview.png"))
            }
        }
        exit(0)
    }

    @MainActor
    static func well(selected: Bool) -> some View {
        MilestoneIconImage(symbol: MilestoneIcon.cigaretteSymbol, size: 14)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .frame(width: 32, height: 32)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? Color.accentColor : Color.primary.opacity(0.08))
            )
    }
}

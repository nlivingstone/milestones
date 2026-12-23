import AppKit
import SwiftUI
import WidgetKit

@main
enum WidgetPreviewRenderer {
    @MainActor
    static func main() {
        let output = URL(fileURLWithPath: CommandLine.arguments.count > 1
            ? CommandLine.arguments[1]
            : FileManager.default.currentDirectoryPath)
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        let snapshot = WidgetSnapshot.preview
        let entry = MilestoneEntry(date: Date(), snapshot: snapshot)

        render(SelectedMilestoneWidgetView(familyOverride: .systemSmall, entry: entry), size: NSSize(width: 170, height: 170), to: output.appendingPathComponent("widget-small.png"))
        render(SelectedMilestoneWidgetView(familyOverride: .systemMedium, entry: entry), size: NSSize(width: 360, height: 170), to: output.appendingPathComponent("widget-medium.png"))
        render(AllMilestonesWidgetView(familyOverride: .systemMedium, entry: entry), size: NSSize(width: 360, height: 170), to: output.appendingPathComponent("widget-all-medium.png"))
        render(AllMilestonesWidgetView(familyOverride: .systemLarge, entry: entry), size: NSSize(width: 360, height: 360), to: output.appendingPathComponent("widget-all-large.png"))
        render(MilestoneDetailWidgetView(entry: entry), size: NSSize(width: 360, height: 360), to: output.appendingPathComponent("widget-detail.png"))
        print("Rendered widget previews")
        exit(0)
    }

    @MainActor
    static func render<Content: View>(_ content: Content, size: NSSize, to url: URL) {
        let framed = content
            .padding(16)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .background {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.18, green: 0.42, blue: 0.78),
                            Color(red: 0.86, green: 0.38, blue: 0.28)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Rectangle().fill(.regularMaterial)
                    Color.black.opacity(0.18)
                }
            }
        let hosting = NSHostingView(rootView: framed)
        hosting.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        if let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: url)
            }
        }
        window.orderOut(nil)
    }
}

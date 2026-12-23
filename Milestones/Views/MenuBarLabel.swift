import AppKit
import SwiftUI

struct MenuBarLabel: View {
    @Environment(AppModel.self) private var model
    @State private var hovering = false
    @State private var collapseTask: Task<Void, Never>?

    private var expanded: Bool {
        model.showsMilestoneInMenuBar || hovering || model.isMenuBarPanelOpen
    }

    var body: some View {
        HStack(spacing: 5) {
            if expanded {
                if let icon = model.menuBarIcon {
                    MilestoneIconImage(symbol: icon, size: 12)
                        .transition(reveal)
                }
                Text(model.menuBarTitle)
                    .monospacedDigit()
                    .transition(reveal)
            } else {
                MenuBarAppIcon(size: 16)
                    .transition(.opacity.combined(with: .scale(scale: 0.86)))
            }
        }
        .frame(
            minWidth: expanded ? model.menuBarReservedWidth : 16,
            alignment: expanded ? .leading : .center
        )
        .animation(model.showsMilestoneInMenuBar ? nil : .spring(duration: 0.28, bounce: 0.08), value: expanded)
        .background(MenuBarHoverTracker(onHover: handleHover))
        .help(model.tooltip)
        .accessibilityLabel(expanded ? model.menuBarTitle : "Milestones")
        .onAppear {
            MenuBarHoverMonitor.shared.onHover = handleHover
            MenuBarHoverMonitor.shared.start()
        }
    }

    private var reveal: AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .move(edge: .leading)).combined(with: .scale(scale: 0.92, anchor: .leading)),
            removal: .opacity.combined(with: .scale(scale: 0.92, anchor: .leading))
        )
    }

    private func handleHover(_ inside: Bool) {
        collapseTask?.cancel()
        if inside {
            hovering = true
            return
        }
        collapseTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            guard !Task.isCancelled else { return }
            hovering = false
        }
    }
}

private struct MenuBarAppIcon: View {
    var size: CGFloat

    var body: some View {
        Image(nsImage: MenuBarIcon.template(size: size))
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

enum MenuBarIcon {
    static func template(size: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let ringRect = rect.insetBy(dx: size * 0.12, dy: size * 0.12)
            let ring = NSBezierPath()
            ring.appendArc(
                withCenter: NSPoint(x: ringRect.midX, y: ringRect.midY),
                radius: ringRect.width / 2,
                startAngle: 118,
                endAngle: 118 - 292,
                clockwise: true
            )
            ring.lineWidth = max(size * 0.11, 1.35)
            ring.lineCapStyle = .round
            NSColor.black.setStroke()
            ring.stroke()

            let endAngle = (118.0 - 292.0) * .pi / 180
            let radius = ringRect.width / 2
            let dotCenter = NSPoint(
                x: ringRect.midX + CGFloat(cos(endAngle)) * radius,
                y: ringRect.midY + CGFloat(sin(endAngle)) * radius
            )
            let dotSize = max(size * 0.16, 2.2)
            let dot = NSBezierPath(ovalIn: NSRect(
                x: dotCenter.x - dotSize / 2,
                y: dotCenter.y - dotSize / 2,
                width: dotSize,
                height: dotSize
            ))
            NSColor.black.setFill()
            dot.fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}

private struct MenuBarHoverTracker: NSViewRepresentable {
    var onHover: (Bool) -> Void

    func makeNSView(context: Context) -> HoverView {
        let view = HoverView()
        view.onHover = onHover
        return view
    }

    func updateNSView(_ nsView: HoverView, context: Context) {
        nsView.onHover = onHover
    }

    final class HoverView: NSView {
        var onHover: ((Bool) -> Void)?

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(
                NSTrackingArea(
                    rect: bounds,
                    options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect, .enabledDuringMouseDrag],
                    owner: self,
                    userInfo: nil
                )
            )
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func mouseEntered(with event: NSEvent) {
            onHover?(true)
        }

        override func mouseExited(with event: NSEvent) {
            onHover?(false)
        }
    }
}

@MainActor
final class MenuBarHoverMonitor: NSObject {
    static let shared = MenuBarHoverMonitor()

    var onHover: ((Bool) -> Void)?

    private weak var button: NSStatusBarButton?
    private var tracking: NSTrackingArea?
    private var retry: Timer?

    func start() {
        attachIfNeeded()
        guard retry == nil else { return }
        retry = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.attachIfNeeded()
            }
        }
    }

    private func attachIfNeeded() {
        guard let found = Self.findStatusBarButton() else { return }
        if button === found, tracking != nil { return }
        if let button, let tracking {
            button.removeTrackingArea(tracking)
        }
        let area = NSTrackingArea(
            rect: found.bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect, .enabledDuringMouseDrag],
            owner: self,
            userInfo: nil
        )
        found.addTrackingArea(area)
        button = found
        tracking = area
        retry?.invalidate()
        retry = nil
    }

    @objc func mouseEntered(with event: NSEvent) {
        onHover?(true)
    }

    @objc func mouseExited(with event: NSEvent) {
        onHover?(false)
    }

    private static func findStatusBarButton() -> NSStatusBarButton? {
        for window in NSApp.windows {
            if let content = window.contentView, let button = findStatusBarButton(in: content) {
                return button
            }
        }
        return nil
    }

    private static func findStatusBarButton(in view: NSView) -> NSStatusBarButton? {
        if let button = view as? NSStatusBarButton {
            return button
        }
        for subview in view.subviews {
            if let button = findStatusBarButton(in: subview) {
                return button
            }
        }
        return nil
    }
}

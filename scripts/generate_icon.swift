import AppKit
import Foundation

let outputRoot = URL(fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : FileManager.default.currentDirectoryPath)

let iconset = outputRoot.appendingPathComponent("AppIcon.iconset", isDirectory: true)
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

let sizes: [(name: String, px: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func drawIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let inset = size * 0.055
    let squircle = NSBezierPath(
        roundedRect: rect.insetBy(dx: inset, dy: inset),
        xRadius: size * 0.225,
        yRadius: size * 0.225
    )

    NSGraphicsContext.current?.imageInterpolation = .high
    NSGraphicsContext.saveGraphicsState()
    squircle.addClip()

    drawBackground(in: rect, size: size)
    drawBezel(size: size)
    drawRing(size: size)
    drawSheen(size: size)

    NSGraphicsContext.restoreGraphicsState()

    image.unlockFocus()
    return image
}

func drawBackground(in rect: NSRect, size: CGFloat) {
    let gradient = NSGradient(colorsAndLocations:
        (NSColor(calibratedRed: 0.18, green: 0.30, blue: 0.27, alpha: 1), 0),
        (NSColor(calibratedRed: 0.10, green: 0.18, blue: 0.16, alpha: 1), 0.52),
        (NSColor(calibratedRed: 0.05, green: 0.09, blue: 0.08, alpha: 1), 1)
    )
    gradient?.draw(in: rect, angle: 250)

    let light = NSGradient(colors: [
        NSColor(calibratedRed: 0.72, green: 0.84, blue: 0.74, alpha: 0.16),
        NSColor(calibratedRed: 0.72, green: 0.84, blue: 0.74, alpha: 0)
    ])
    light?.draw(
        fromCenter: NSPoint(x: size * 0.32, y: size * 0.74),
        radius: 0,
        toCenter: NSPoint(x: size * 0.32, y: size * 0.74),
        radius: size * 0.50,
        options: []
    )

    let vignette = NSGradient(colors: [
        NSColor(calibratedWhite: 0, alpha: 0),
        NSColor(calibratedWhite: 0, alpha: 0.28)
    ])
    vignette?.draw(
        fromCenter: NSPoint(x: size * 0.50, y: size * 0.50),
        radius: size * 0.18,
        toCenter: NSPoint(x: size * 0.50, y: size * 0.50),
        radius: size * 0.62,
        options: []
    )
}

func drawBezel(size: CGFloat) {
    let center = NSPoint(x: size * 0.50, y: size * 0.50)
    let outer = NSBezierPath()
    outer.appendArc(withCenter: center, radius: size * 0.345, startAngle: 0, endAngle: 360)
    outer.lineWidth = max(size * 0.010, 0.8)
    NSColor(calibratedRed: 0.93, green: 0.84, blue: 0.62, alpha: 0.16).setStroke()
    outer.stroke()

    let inner = NSBezierPath()
    inner.appendArc(withCenter: center, radius: size * 0.205, startAngle: 0, endAngle: 360)
    inner.lineWidth = max(size * 0.008, 0.7)
    NSColor(calibratedWhite: 1, alpha: 0.06).setStroke()
    inner.stroke()

    for index in 0..<24 {
        let angle = CGFloat(index) / 24 * 2 * .pi
        let major = index.isMultiple(of: 6)
        let innerRadius = size * (major ? 0.318 : 0.328)
        let outerRadius = size * 0.345
        let tick = NSBezierPath()
        tick.move(to: NSPoint(
            x: center.x + cos(angle) * innerRadius,
            y: center.y + sin(angle) * innerRadius
        ))
        tick.line(to: NSPoint(
            x: center.x + cos(angle) * outerRadius,
            y: center.y + sin(angle) * outerRadius
        ))
        tick.lineWidth = max(size * (major ? 0.010 : 0.006), major ? 0.8 : 0.5)
        tick.lineCapStyle = .round
        NSColor(calibratedRed: 0.93, green: 0.84, blue: 0.62, alpha: major ? 0.42 : 0.20).setStroke()
        tick.stroke()
    }
}

func drawRing(size: CGFloat) {
    let center = NSPoint(x: size * 0.50, y: size * 0.50)
    let radius = size * 0.26
    let start: CGFloat = 118
    let end: CGFloat = 118 - 292

    let track = NSBezierPath()
    track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
    track.lineWidth = max(size * 0.052, 1.6)
    NSColor(calibratedWhite: 1, alpha: 0.06).setStroke()
    track.stroke()

    strokeGradientArc(
        center: center,
        radius: radius,
        startAngle: start,
        endAngle: end,
        lineWidth: max(size * 0.058, 1.8),
        colors: [
            NSColor(calibratedRed: 0.78, green: 0.64, blue: 0.38, alpha: 1),
            NSColor(calibratedRed: 0.95, green: 0.86, blue: 0.62, alpha: 1),
            NSColor(calibratedRed: 0.99, green: 0.94, blue: 0.78, alpha: 1)
        ]
    )

    let highlight = NSBezierPath()
    highlight.appendArc(
        withCenter: center,
        radius: radius + size * 0.012,
        startAngle: start - 8,
        endAngle: end + 18,
        clockwise: true
    )
    highlight.lineWidth = max(size * 0.010, 0.7)
    highlight.lineCapStyle = .round
    NSColor(calibratedRed: 1.0, green: 0.97, blue: 0.88, alpha: 0.28).setStroke()
    highlight.stroke()

    let endAngle = end * .pi / 180
    let dotCenter = NSPoint(
        x: center.x + cos(endAngle) * radius,
        y: center.y + sin(endAngle) * radius
    )
    fillCircle(center: dotCenter, radius: size * 0.058, color: NSColor(calibratedRed: 0.78, green: 0.64, blue: 0.38, alpha: 0.35))
    fillCircle(center: dotCenter, radius: size * 0.046, color: NSColor(calibratedRed: 0.98, green: 0.93, blue: 0.78, alpha: 1))
    fillCircle(
        center: NSPoint(x: dotCenter.x - size * 0.012, y: dotCenter.y + size * 0.012),
        radius: size * 0.014,
        color: NSColor(calibratedWhite: 1, alpha: 0.70)
    )
}

func strokeGradientArc(
    center: NSPoint,
    radius: CGFloat,
    startAngle: CGFloat,
    endAngle: CGFloat,
    lineWidth: CGFloat,
    colors: [NSColor]
) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    let path = CGMutablePath()
    path.addArc(
        center: center,
        radius: radius,
        startAngle: startAngle * .pi / 180,
        endAngle: endAngle * .pi / 180,
        clockwise: true
    )
    let stroked = path.copy(
        strokingWithWidth: lineWidth,
        lineCap: .round,
        lineJoin: .round,
        miterLimit: 0
    )

    context.saveGState()
    context.addPath(stroked)
    context.clip()
    let gradient = NSGradient(colors: colors)
    gradient?.draw(
        from: NSPoint(x: center.x - radius, y: center.y + radius),
        to: NSPoint(x: center.x + radius, y: center.y - radius),
        options: []
    )
    context.restoreGState()
}

func drawSheen(size: CGFloat) {
    let sheen = NSGradient(colors: [
        NSColor(calibratedWhite: 1, alpha: 0.10),
        NSColor(calibratedWhite: 1, alpha: 0)
    ])
    sheen?.draw(
        fromCenter: NSPoint(x: size * 0.50, y: size * 0.98),
        radius: 0,
        toCenter: NSPoint(x: size * 0.50, y: size * 0.98),
        radius: size * 0.40,
        options: []
    )
}

func fillCircle(center: NSPoint, radius: CGFloat, color: NSColor) {
    let circle = NSBezierPath(ovalIn: NSRect(
        x: center.x - radius,
        y: center.y - radius,
        width: radius * 2,
        height: radius * 2
    ))
    color.setFill()
    circle.fill()
}

func writePNG(_ image: NSImage, to url: URL, pixels: Int) throws {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.clear.setFill()
    NSRect(x: 0, y: 0, width: pixels, height: pixels).fill()
    image.draw(
        in: NSRect(x: 0, y: 0, width: pixels, height: pixels),
        from: .zero,
        operation: .sourceOver,
        fraction: 1
    )
    NSGraphicsContext.restoreGraphicsState()

    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "icon", code: 1)
    }
    try data.write(to: url)
}

let master = drawIcon(size: 1024)
for item in sizes {
    try writePNG(master, to: iconset.appendingPathComponent(item.name), pixels: item.px)
}

print(iconset.path)

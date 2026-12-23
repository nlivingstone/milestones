import SwiftUI

struct MilestoneIconImage: View {
    let symbol: String
    var size: CGFloat = 14

    var body: some View {
        Group {
            if symbol == MilestoneIcon.cigaretteSymbol {
                CigaretteIcon()
                    .frame(width: size + 3, height: size + 3)
            } else {
                Image(systemName: symbol)
                    .font(.system(size: size, weight: .semibold))
            }
        }
        .accessibilityHidden(true)
    }
}

private struct CigaretteIcon: View {
    var body: some View {
        Canvas { context, size in
            let line = max(size.width * 0.08, 1.1)
            let bodyHeight = size.height * 0.22
            let body = CGRect(
                x: size.width * 0.08,
                y: size.height * 0.52,
                width: size.width * 0.70,
                height: bodyHeight
            )

            context.fill(
                Path(roundedRect: body, cornerRadius: bodyHeight / 2),
                with: .foreground
            )

            let filter = CGRect(
                x: body.minX,
                y: body.minY,
                width: body.width * 0.30,
                height: body.height
            )
            context.drawLayer { layer in
                layer.opacity = 0.38
                layer.fill(
                    Path(roundedRect: filter, cornerRadius: bodyHeight / 2),
                    with: .foreground
                )
            }

            let ember = CGRect(
                x: body.maxX - bodyHeight * 0.55,
                y: body.minY,
                width: bodyHeight * 0.55,
                height: body.height
            )
            context.drawLayer { layer in
                layer.opacity = 0.7
                layer.fill(Path(ellipseIn: ember), with: .foreground)
            }

            var smoke = Path()
            smoke.move(to: CGPoint(x: body.maxX - size.width * 0.02, y: body.minY - size.height * 0.04))
            smoke.addCurve(
                to: CGPoint(x: body.maxX + size.width * 0.02, y: size.height * 0.16),
                control1: CGPoint(x: body.maxX + size.width * 0.12, y: body.minY - size.height * 0.10),
                control2: CGPoint(x: body.maxX - size.width * 0.08, y: size.height * 0.28)
            )
            context.stroke(smoke, with: .foreground, style: StrokeStyle(lineWidth: line, lineCap: .round))

            var smoke2 = Path()
            smoke2.move(to: CGPoint(x: body.maxX - size.width * 0.10, y: body.minY - size.height * 0.02))
            smoke2.addCurve(
                to: CGPoint(x: body.maxX - size.width * 0.16, y: size.height * 0.12),
                control1: CGPoint(x: body.maxX - size.width * 0.02, y: body.minY - size.height * 0.16),
                control2: CGPoint(x: body.maxX - size.width * 0.22, y: size.height * 0.24)
            )
            context.stroke(smoke2, with: .foreground, style: StrokeStyle(lineWidth: line * 0.85, lineCap: .round))
        }
    }
}

import SwiftUI

struct BrandMark: View {
    var size: CGFloat = 36
    @Environment(\.gardenPalette) private var palette

    var body: some View {
        Canvas { context, bounds in
            let scale = bounds.width / 48
            context.scaleBy(x: scale, y: scale)
            let bridge = Path(roundedRect: CGRect(x: 16, y: 6, width: 16, height: 19), cornerRadius: 4)
            context.fill(bridge, with: .color(palette.fern))

            // Mirror the whole barrel so the two lenses stay perfectly round.
            let barrel = Path { path in
                path.move(to: CGPoint(x: 1.4, y: 16.4))
                path.addLine(to: CGPoint(x: 8, y: 4))
                path.addCurve(to: CGPoint(x: 21, y: 5),
                              control1: CGPoint(x: 10.5, y: -1.5),
                              control2: CGPoint(x: 20, y: -1.5))
                path.addLine(to: CGPoint(x: 24, y: 22))
                path.addArc(center: CGPoint(x: 12, y: 22), radius: 12,
                            startAngle: .zero, endAngle: .degrees(208), clockwise: false)
                path.closeSubpath()
            }
            let lens = Path(ellipseIn: CGRect(x: 4.5, y: 14.5, width: 15, height: 15))
            for _ in 0..<2 {
                context.fill(barrel, with: .color(palette.fern))
                context.fill(lens, with: .color(palette.stem))
                context.translateBy(x: 48, y: 0)
                context.scaleBy(x: -1, y: 1)
            }
        }
        .frame(width: size * 48 / 42, height: size * 34 / 42)
        .frame(height: size)
        .accessibilityHidden(true)
    }
}

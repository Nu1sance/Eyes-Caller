import SwiftUI

/// Joint angles in degrees, evaluated on the garden's existing clock.
struct CompanionPose {
    var shoulders = 0.0
    var rise = 0.0
    var nod = 0.0
    var scarf = 0.0
    var feet = 0.0
    var blink = 0.0

    init(phase: SessionPhase, time: TimeInterval, moving: Bool) {
        guard moving else { return }
        let breath = sin(time * 1.48)
        let strength = phase == .resting ? 0.22 : 1.0
        shoulders = strength * (0.72 * breath + 0.48 * sin(time * 0.79))
        rise = strength * (1 + breath) * 1.9
        scarf = strength * (3.6 * sin(time * 1.84) + 1.6 * sin(time * 3.15))

        // The feet come to rest for a few beats between swings.
        let swing = (1 + sin(time * 0.51)) / 2
        feet = strength * (1.1 + 4.7 * swing) * sin(time * 3.45)
        guard phase != .resting else { return }

        let glance = max(0, sin(time * 0.59))
        nod = -3.9 * glance * glance + 0.9 * sin(time * 1.48 - 0.5)
        if phase == .focus || phase == .ready {
            let cycle = time.truncatingRemainder(dividingBy: 11.8)
            for beat in [1.8, 6.1, 6.5, 10.25] {
                blink = max(blink, min(1, (0.15 - abs(cycle - beat)) / 0.09))
            }
        }
    }
}

/// Each 1024 × 1536 drawing shares a 448 × 672 coordinate system. The paths
/// below are in those logical units, so the source stays at full resolution.
struct WindowCompanion: View {
    let phase: SessionPhase
    let pose: CompanionPose

    var body: some View {
        let image = GardenArt.figure(phase)
        Canvas { canvas, size in
            canvas.scaleBy(x: size.width / 448, y: size.height / 672)
            let figure = canvas.resolve(image)
            let bounds = CGRect(x: 0, y: 0, width: 448, height: 672)

            func draw(_ context: GraphicsContext, inside region: Path) {
                var part = context
                part.clip(to: region)
                part.draw(figure, in: bounds)
            }

            // Keep the hem on the sill. The lean tapers to zero at the hip,
            // so fingers, strap, lenses and knees never split during a breath.
            canvas.translateBy(x: 0, y: 493)
            canvas.concatenate(CGAffineTransform(a: 1, b: 0, c: -tan(pose.shoulders * .pi / 180),
                                                 d: 1 + pose.rise / 300, tx: 0, ty: 0))
            canvas.translateBy(x: 0, y: -493)

            var legs = canvas
            legs.turn(pose.feet, around: CGPoint(x: 321, y: 482))
            draw(legs, inside: Self.boots)

            var body = canvas
            // The child holds the binoculars against the face while looking out.
            if phase != .resting {
                var head = canvas
                head.turn(pose.nod, around: CGPoint(x: 216, y: 208))
                draw(head, inside: Self.neckline(for: phase, overlap: 5))
                if pose.blink > 0 { eyelid(in: &head) }
                body.clip(to: Self.neckline(for: phase, overlap: 0), options: .inverse)
            }
            body.clip(to: Self.scarfInset, options: .inverse)
            draw(body, inside: Self.seat)

            // Backing under the fringe, revealed when the scarf lifts.
            canvas.fill(Self.scarfBacking, with: .color(Color(hex: 0x65633A)))
            var scarf = canvas
            scarf.turn(pose.scarf, around: CGPoint(x: 116, y: 245))
            draw(scarf, inside: Self.scarf)
        }
    }

    private func eyelid(in context: inout GraphicsContext) {
        let ready = phase == .ready
        context.translateBy(x: ready ? 250 : 256, y: ready ? 133 : 161)
        context.rotate(by: .degrees(ready ? -14 : 10))
        let h = ready ? 13.0 : 11.0
        let bottom = h * (2 * pose.blink - 1)
        let lid = Path(roundedRect: CGRect(x: -10, y: -h, width: 20, height: 2 * h), cornerRadius: 6)
        context.clip(to: lid)
        let paint = Gradient(colors: [Color(hex: ready ? 0xFCC498 : 0xFAC18B),
                                      Color(hex: ready ? 0xFCC196 : 0xF9B77E)])
        context.fill(Path(CGRect(x: -10, y: -h, width: 20, height: h + bottom)),
                     with: .linearGradient(paint, startPoint: CGPoint(x: 0, y: -h),
                                           endPoint: CGPoint(x: 0, y: h)))
        var lash = Path()
        let y = min(bottom, 2)
        lash.move(to: CGPoint(x: -8, y: y - 1))
        lash.addQuadCurve(to: CGPoint(x: 8, y: y - 2), control: CGPoint(x: 0, y: y + 5))
        context.stroke(lash, with: .color(Color(hex: 0x3E251C)),
                       style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
    }

    // Overlap only the bare leg between the rolled cuffs and the socks.
    private static let seat = Path { path in
        path.addLines([.zero, CGPoint(x: 448, y: 0), CGPoint(x: 448, y: 484),
                       CGPoint(x: 326, y: 484), CGPoint(x: 316, y: 492),
                       CGPoint(x: 271, y: 495), CGPoint(x: 259, y: 505),
                       CGPoint(x: 0, y: 505)])
        path.closeSubpath()
    }

    private static let boots = Path { path in
        path.addLines([CGPoint(x: 271, y: 488), CGPoint(x: 316, y: 469),
                       CGPoint(x: 324, y: 479), CGPoint(x: 372, y: 463),
                       CGPoint(x: 372, y: 485), CGPoint(x: 448, y: 485),
                       CGPoint(x: 448, y: 672), CGPoint(x: 226, y: 672),
                       CGPoint(x: 226, y: 499), CGPoint(x: 271, y: 499)])
        path.closeSubpath()
    }

    private static let scarf = Path { path in
        path.addLines([CGPoint(x: 0, y: 218), CGPoint(x: 136, y: 244)])
        path.addQuadCurve(to: CGPoint(x: 109, y: 340), control: CGPoint(x: 108, y: 291))
        path.addLine(to: CGPoint(x: 0, y: 340))
        path.closeSubpath()
    }

    private static let scarfInset = Path { path in
        path.addLines([CGPoint(x: 0, y: 230), CGPoint(x: 124, y: 250),
                       CGPoint(x: 96, y: 322), CGPoint(x: 76, y: 338),
                       CGPoint(x: 0, y: 338)])
        path.closeSubpath()
    }

    private static let scarfBacking = Path { path in
        path.addLines([CGPoint(x: 74, y: 340), CGPoint(x: 92, y: 306),
                       CGPoint(x: 106, y: 306), CGPoint(x: 106, y: 340)])
        path.closeSubpath()
    }

    // Overlap at the collar, tapering to a single edge under the chin. The
    // raised binoculars in the ready pose must stay entirely on the body.
    private static func neckline(for phase: SessionPhase, overlap: CGFloat) -> Path {
        let collar = phase == .focus ? 189.0 : 193.0
        let chin = phase == .focus ? 215.0 : 199.0
        let neck = phase == .focus ? CGPoint(x: 227, y: 210) : CGPoint(x: 233, y: 209)
        return Path { path in
            path.addLines([.zero, CGPoint(x: 310, y: 0), CGPoint(x: 310, y: 166),
                           CGPoint(x: 283, y: 182), CGPoint(x: 283, y: chin),
                           CGPoint(x: 242, y: chin), neck,
                           CGPoint(x: 220, y: 212 + overlap)])
            path.addCurve(to: CGPoint(x: 122, y: collar + 4 + overlap),
                          control1: CGPoint(x: 199, y: 197 + overlap),
                          control2: CGPoint(x: 156, y: collar - 5 + overlap))
            path.addLine(to: CGPoint(x: 0, y: collar + 4 + overlap))
            path.closeSubpath()
        }
    }
}

private extension GraphicsContext {
    mutating func turn(_ angle: Double, around pivot: CGPoint) {
        translateBy(x: pivot.x, y: pivot.y)
        rotate(by: .degrees(angle))
        translateBy(x: -pivot.x, y: -pivot.y)
    }
}

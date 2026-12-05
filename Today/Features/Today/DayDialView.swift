import SwiftUI

/// Событие на суточном циферблате.
struct DialEvent: Identifiable {
    let id = UUID()
    /// Начало в часах от полуночи: 13.5 = 13:30.
    let startHour: Double
    let durationHours: Double
    let color: Color
    let icon: String
}

/// Циферблат на 24 часа: углы считаются как час / 24 × 360°.
struct DayDialView: View {
    let events: [DialEvent]

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 20
            guard radius > 12 else { return }

            let thickness: CGFloat = 14

            let ring = Path(ellipseIn: CGRect(x: center.x - radius,
                                              y: center.y - radius,
                                              width: radius * 2,
                                              height: radius * 2))
            context.stroke(ring, with: .color(Theme.border), lineWidth: thickness)

            for event in events {
                draw(event, in: &context, center: center, radius: radius, thickness: thickness)
            }

            drawNow(in: &context, center: center, radius: radius, thickness: thickness)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func draw(_ event: DialEvent,
                      in context: inout GraphicsContext,
                      center: CGPoint,
                      radius: CGFloat,
                      thickness: CGFloat) {
        let start = Angle.degrees(event.startHour / 24 * 360 - 90)
        let end = Angle.degrees((event.startHour + event.durationHours) / 24 * 360 - 90)

        var arc = Path()
        arc.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
        context.stroke(arc,
                       with: .color(event.color),
                       style: StrokeStyle(lineWidth: thickness, lineCap: .round))

        let mid = Angle.degrees((event.startHour + event.durationHours / 2) / 24 * 360 - 90)
        let point = CGPoint(x: center.x + cos(mid.radians) * radius,
                            y: center.y + sin(mid.radians) * radius)

        let symbol = Text(Image(systemName: event.icon)).font(.system(size: 11))
        context.draw(context.resolve(symbol), at: point)
    }

    private func drawNow(in context: inout GraphicsContext,
                         center: CGPoint,
                         radius: CGFloat,
                         thickness: CGFloat) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let fraction = Double(components.hour ?? 0) + Double(components.minute ?? 0) / 60
        let angle = Angle.degrees(fraction / 24 * 360 - 90)

        var hand = Path()
        hand.move(to: center)
        hand.addLine(to: CGPoint(x: center.x + cos(angle.radians) * (radius - thickness / 2),
                                 y: center.y + sin(angle.radians) * (radius - thickness / 2)))
        context.stroke(hand, with: .color(Theme.text.opacity(0.55)), lineWidth: 2)
    }
}

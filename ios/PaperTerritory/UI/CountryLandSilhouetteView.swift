import SwiftUI

/// Organic Paper.io 2-style vector landmass silhouette varying subtly per country ID.
struct CountryLandShape: Shape {
    let seed: Int

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let v = CGFloat(seed % 5) * 0.03
        var path = Path()
        path.move(to: CGPoint(x: w * (0.08 + v), y: h * 0.36))
        path.addCurve(
            to: CGPoint(x: w * 0.42, y: h * (0.14 + v * 0.5)),
            control1: CGPoint(x: w * 0.14, y: h * 0.12),
            control2: CGPoint(x: w * 0.30, y: h * 0.08)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.86, y: h * (0.24 - v * 0.4)),
            control1: CGPoint(x: w * 0.58, y: h * 0.22),
            control2: CGPoint(x: w * 0.74, y: h * 0.06)
        )
        path.addCurve(
            to: CGPoint(x: w * (0.93 - v * 0.5), y: h * 0.64),
            control1: CGPoint(x: w * 0.98, y: h * 0.36),
            control2: CGPoint(x: w * 0.99, y: h * 0.52)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.54, y: h * (0.86 - v * 0.4)),
            control1: CGPoint(x: w * 0.84, y: h * 0.84),
            control2: CGPoint(x: w * 0.68, y: h * 0.94)
        )
        path.addCurve(
            to: CGPoint(x: w * (0.08 + v), y: h * 0.36),
            control1: CGPoint(x: w * 0.32, y: h * 0.88),
            control2: CGPoint(x: w * 0.02, y: h * 0.66)
        )
        path.closeSubpath()
        return path
    }
}

/// Interactive Paper.io 2 landmass preview showing cumulative country progress (0% -> 100%)
/// with 2.5D bevel shadow, flag pole, and floating equipped skin avatar.
struct CountryLandSilhouetteView: View {
    let country: CountryStage
    let progressPercent: Double
    let fillHex: UInt32
    var equippedSkin: SkinDefinition?
    var width: CGFloat = 240
    var height: CGFloat = 128

    private var shapeSeed: Int {
        country.id.utf8.reduce(0) { $0 + Int($1) }
    }

    private var clampedFraction: CGFloat {
        CGFloat(min(1.0, max(0.0, progressPercent / 100.0)))
    }

    var body: some View {
        let landShape = CountryLandShape(seed: shapeSeed)
        ZStack {
            landShape
                .fill(Color(hex: 0x0C_4A_6E).opacity(0.32))
                .offset(y: 7)

            landShape
                .fill(Color.white.opacity(0.95))

            GeometryReader { geo in
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: fillHex), Color(hex: fillHex).opacity(0.84)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: geo.size.width * clampedFraction)
                    .animation(.easeOut(duration: 0.65), value: clampedFraction)
            }
            .clipShape(landShape)

            landShape
                .stroke(Color.white, lineWidth: 2.5)

            HStack {
                Spacer()
                VStack(spacing: 0) {
                    CountryFlagBadgeView(style: country.flag, width: 32, height: 21)
                    Rectangle()
                        .fill(Color(hex: 0xFA_CC_15))
                        .frame(width: 3, height: 22)
                }
                .offset(x: -width * 0.14, y: -height * 0.22)
            }

            if let skin = equippedSkin {
                SkinAvatarView(skin: skin, size: 62)
                    .shadow(color: Color.black.opacity(0.28), radius: 6, y: 5)
                    .offset(y: -10)
            }
        }
        .frame(width: width, height: height)
    }
}

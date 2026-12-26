import SwiftUI

/// Native vector rendering of the IG Stamp brand mark (matches Support/AppIcon.png).
/// Renders as a transparent freeform silhouette with zero background box.
public struct BrandLogo: View {
    public var size: CGFloat

    public init(size: CGFloat = 44) {
        self.size = size
    }

    private static let berry = Color(red: 0.882, green: 0.114, blue: 0.455)      // #E11D74
    private static let ink = Color(red: 0.094, green: 0.098, blue: 0.125)        // #181920
    private static let cream = Color(red: 1.0, green: 0.992, blue: 0.973)        // #FFFDF8
    private static let amber = Color(red: 0.961, green: 0.620, blue: 0.043)      // #F59E0B
    private static let sheen = Color(red: 1.0, green: 0.459, blue: 0.690)        // #FF75B0

    public var body: some View {
        let s = size / 512.0
        ZStack {
            // Subtle outer cream halo so the dark #181920 ink border reads crisply on dark dashboards
            stampContent(s: s, haloOnly: true)
            stampContent(s: s, haloOnly: false)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func stampContent(s: CGFloat, haloOnly: Bool) -> some View {
        let haloWidth = 14.0 * s
        ZStack {
            // Tilted IG Stamp camera square
            ZStack {
                if haloOnly {
                    RoundedRectangle(cornerRadius: 88 * s, style: .continuous)
                        .fill(Self.cream)
                        .frame(width: (312 + 28) * s + haloWidth, height: (312 + 28) * s + haloWidth)
                } else {
                    RoundedRectangle(cornerRadius: 88 * s, style: .continuous)
                        .fill(Self.berry)
                        .frame(width: 312 * s, height: 312 * s)
                        .overlay {
                            RoundedRectangle(cornerRadius: 88 * s, style: .continuous)
                                .stroke(Self.ink, lineWidth: 28 * s)
                        }

                    // Tactile top sheen highlight
                    Capsule()
                        .fill(Self.sheen.opacity(0.45))
                        .frame(width: 184 * s, height: 10 * s)
                        .offset(y: -130 * s)

                    // Inner cream viewfinder ring
                    RoundedRectangle(cornerRadius: 62 * s, style: .continuous)
                        .stroke(Self.cream, lineWidth: 28 * s)
                        .frame(width: 224 * s, height: 224 * s)

                    // Glossy dark lens eye with cream ring & highlight pip
                    Circle()
                        .fill(Self.ink)
                        .frame(width: 112 * s, height: 112 * s)
                        .overlay {
                            Circle().stroke(Self.cream, lineWidth: 22 * s)
                        }
                    Circle()
                        .fill(Self.cream)
                        .frame(width: 28 * s, height: 28 * s)
                        .offset(x: -16 * s, y: -16 * s)

                    // Amber flash pip
                    Circle()
                        .fill(Self.amber)
                        .frame(width: 36 * s, height: 36 * s)
                        .overlay {
                            Circle().stroke(Self.ink, lineWidth: 8 * s)
                        }
                        .offset(x: 64 * s, y: -64 * s)
                }
            }
            .offset(x: -14 * s, y: -10 * s)
            .rotationEffect(.degrees(-7))

            // Chunky floating download sticker badge (bottom-right)
            ZStack {
                if haloOnly {
                    Circle()
                        .fill(Self.cream)
                        .frame(width: (176 + 24) * s + haloWidth, height: (176 + 24) * s + haloWidth)
                } else {
                    Circle()
                        .fill(Self.cream)
                        .frame(width: 176 * s, height: 176 * s)
                        .overlay {
                            Circle().stroke(Self.ink, lineWidth: 24 * s)
                        }

                    // Bold dark-outlined downward arrow
                    ArrowGlyph()
                        .stroke(Self.ink, style: StrokeStyle(lineWidth: 34 * s, lineCap: .round, lineJoin: .round))
                        .frame(width: 80 * s, height: 86 * s)
                        .offset(y: -2 * s)

                    // Amber inner downward arrow
                    ArrowGlyph()
                        .stroke(Self.amber, style: StrokeStyle(lineWidth: 14 * s, lineCap: .round, lineJoin: .round))
                        .frame(width: 80 * s, height: 86 * s)
                        .offset(y: -2 * s)
                }
            }
            .offset(x: 118 * s, y: 118 * s)
        }
        .scaleEffect(0.88)
    }
}

private struct ArrowGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let mid = rect.midX
        path.move(to: CGPoint(x: mid, y: rect.minY))
        path.addLine(to: CGPoint(x: mid, y: rect.maxY - rect.height * 0.07))
        path.move(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.035))
        path.addLine(to: CGPoint(x: mid, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY + rect.height * 0.035))
        return path
    }
}

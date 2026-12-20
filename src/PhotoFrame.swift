import SwiftUI

enum PhotoTheme: String, CaseIterable {
    case space = "Space"
    case ocean = "Ocean"
    case farm = "Farm animals"
    case plain = "Black"

    var colors: [Color] {
        switch self {
        case .space: return [Color(red: 0.06, green: 0.07, blue: 0.24), .indigo, .purple]
        case .ocean: return [.mint, .cyan, .blue, .indigo]
        case .farm: return [.cyan, Color(red: 0.78, green: 0.94, blue: 1), .yellow]
        case .plain: return [.black, .black]
        }
    }

    var stickers: [String] {
        switch self {
        case .space: return ["🪐", "🌙", "🛸", "👩‍🚀", "🌎", "🚀"]
        case .ocean: return ["🐬", "🐢", "🐠", "🐡", "🐙", "🦀"]
        case .farm: return ["☀️", "☁️", "🐝", "🦋", "🐄", "🐑"]
        case .plain: return []
        }
    }
}

struct PhotoFrame: View {
    let image: NSImage
    let theme: PhotoTheme

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let margin = theme == .plain ? 0 : min(size.width * 0.11, size.height * 0.14)
            ZStack {
                LinearGradient(colors: theme.colors, startPoint: .top, endPoint: .bottom)
                if theme != .plain {
                    Canvas { context, bounds in
                        let w = bounds.width
                        let h = bounds.height
                        for i in 0..<160 {
                            let x = CGFloat(i * 73 % 163) / 163 * w
                            let y = CGFloat(i * i * 13 % 347) / 347 * h
                            let r = margin * CGFloat(i % 5 + 1) * (theme == .ocean ? 0.018 : 0.006)
                            let dot = Path(
                                ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2))
                            if theme == .ocean {
                                context.stroke(
                                    dot, with: .color(.white.opacity(0.45)), lineWidth: 2)
                            } else if theme == .space {
                                context.fill(dot, with: .color(.white.opacity(0.75)))
                            }
                        }
                        for i in 0..<3 {
                            let y = h * (0.79 + CGFloat(i) * 0.07)
                            var wave = Path()
                            wave.move(to: CGPoint(x: 0, y: y))
                            let rise = h * (i == 1 ? 0.16 : -0.16)
                            wave.addCurve(
                                to: CGPoint(x: w, y: y),
                                control1: CGPoint(x: w * 0.35, y: y + rise),
                                control2: CGPoint(x: w * 0.65, y: y - rise))
                            wave.addLine(to: CGPoint(x: w, y: h))
                            wave.addLine(to: CGPoint(x: 0, y: h))
                            let fill: Color =
                                theme == .farm ? [.mint, .green, .teal][i] : .white.opacity(0.10)
                            context.fill(wave, with: .color(fill))
                        }
                        for (i, icon) in theme.stickers.enumerated() {
                            let x = i.isMultiple(of: 2) ? margin / 2 : w - margin / 2
                            let y = [margin * 0.65, h / 2, h - margin * 0.65][i / 2]
                            context.draw(
                                Text(icon).font(.system(size: margin * 0.68)),
                                at: CGPoint(x: x, y: y))
                        }
                    }.accessibilityHidden(true)
                }
                Image(nsImage: image).resizable().scaledToFit()
                    .border(.white, width: margin * 0.045)
                    .shadow(color: .black.opacity(0.28), radius: margin * 0.1)
                    .padding(.horizontal, margin)
                    .padding(.vertical, margin * 0.48)
            }
        }.ignoresSafeArea()
    }
}

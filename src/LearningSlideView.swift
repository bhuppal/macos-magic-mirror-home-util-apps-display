import SwiftUI

/// A responsive, high-contrast board with large letters or numbers.
struct LearningSlideView: View {
    let slide: LearningSlide

    private let colors: [Color] = [
        Color(red: 0.99, green: 0.82, blue: 0.37),
        Color(red: 0.46, green: 0.87, blue: 0.96),
        Color(red: 0.98, green: 0.65, blue: 0.78),
        Color(red: 0.64, green: 0.91, blue: 0.66),
        Color(red: 0.79, green: 0.72, blue: 1.00)
    ]

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let margin = max(8, min(width, height) * 0.035)
            let spacing = max(4, margin * 0.45)
            let columns = slide.columns(landscape: width >= height)
            let rows = (slide.symbols.count + columns - 1) / columns
            let headerHeight = max(20, height * 0.14)
            let cellWidth = max(1, (width - 2 * margin - CGFloat(columns - 1) * spacing) / CGFloat(columns))
            let cellHeight = max(1, (height - 2 * margin - headerHeight - CGFloat(rows) * spacing) / CGFloat(rows))
            let fontSize = max(1, min(cellHeight * 0.70, cellWidth * (slide.isAlphabet ? 0.72 : 0.48)))
            VStack(spacing: spacing) {
                VStack(spacing: 2) {
                    Text(slide.isAlphabet ? "LET'S LEARN THE ALPHABET" : "LET'S PRACTICE COUNTING")
                        .font(.system(size: max(8, headerHeight * 0.17), weight: .semibold, design: .rounded))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.78))
                    Text(slide.title)
                        .font(.system(size: max(12, headerHeight * 0.46), weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .frame(maxWidth: .infinity)
                .frame(height: headerHeight)
                .accessibilityAddTraits(.isHeader)
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(row * columns..<min((row + 1) * columns, slide.symbols.count), id: \.self) { index in
                            Text(slide.symbols[index])
                                .font(.system(size: fontSize, weight: .heavy, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.3)
                                .foregroundStyle(colors[(index + row) % colors.count])
                                .frame(width: cellWidth, height: cellHeight)
                                .background(
                                    RoundedRectangle(cornerRadius: min(24, cellHeight * 0.14))
                                        .fill(Color.white.opacity(0.09))
                                )
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(margin)
            .frame(width: width, height: height)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.11, blue: 0.24),
                         Color(red: 0.15, green: 0.10, blue: 0.31)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}

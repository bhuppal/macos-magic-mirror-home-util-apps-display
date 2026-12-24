import SwiftUI

/// A responsive, high-contrast board with large letters or numbers.
struct LearningSlideView: View {
    let slide: LearningSlide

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
            let widthFactor: CGFloat = slide.isAlphabet ? 0.72 : (slide.symbols.last?.count == 3 ? 0.48 : 0.66)
            let fontSize = max(1, min(cellHeight * 0.70, cellWidth * widthFactor))
            VStack(spacing: spacing) {
                VStack(spacing: 2) {
                    Text(slide.isAlphabet ? "LET'S LEARN THE ALPHABET" : "LET'S PRACTICE COUNTING")
                        .font(.system(size: max(8, headerHeight * 0.17), weight: .semibold, design: .rounded))
                        .tracking(1)
                        .foregroundStyle(Color.black.opacity(0.70))
                    Text(slide.title)
                        .font(.system(size: max(12, headerHeight * 0.46), weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.black)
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
                                .foregroundStyle(Color.black)
                                .frame(width: cellWidth, height: cellHeight)
                                .background(
                                    RoundedRectangle(cornerRadius: min(24, cellHeight * 0.14))
                                        .fill(Color(white: 0.975))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: min(24, cellHeight * 0.14))
                                                .strokeBorder(Color.black.opacity(0.12), lineWidth: 1)
                                        }
                                )
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(margin)
            .frame(width: width, height: height)
        }
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }
}

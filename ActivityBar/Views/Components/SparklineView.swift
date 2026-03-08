import SwiftUI

struct SparklineView: View {
    let data: [Double]
    var color: Color = .accentColor
    var height: CGFloat = 24

    var body: some View {
        GeometryReader { geo in
            let maxVal = max(data.max() ?? 1, 1)
            let points = data.enumerated().map { i, val in
                CGPoint(
                    x: data.count > 1 ? geo.size.width * CGFloat(i) / CGFloat(data.count - 1) : 0,
                    y: geo.size.height * (1 - CGFloat(val / maxVal))
                )
            }

            if points.count > 1 {
                Path { path in
                    path.move(to: points[0])
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                }
                .stroke(color, lineWidth: 1.5)

                Path { path in
                    path.move(to: CGPoint(x: points[0].x, y: geo.size.height))
                    path.addLine(to: points[0])
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                    path.addLine(to: CGPoint(x: points.last!.x, y: geo.size.height))
                    path.closeSubpath()
                }
                .fill(color.opacity(0.1))
            }
        }
        .frame(height: height)
    }
}

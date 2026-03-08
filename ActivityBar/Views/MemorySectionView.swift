import SwiftUI

struct MemorySectionView: View {
    let usage: MemoryUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(icon: "memorychip", title: "Memory", value: "\(usage.usedPercentage)%")
            SegmentedBarView(segments: memorySegments)
            HStack(spacing: 12) {
                legendItem(color: .blue, label: "App", value: usage.app.formattedBytes)
                legendItem(color: .orange, label: "Wired", value: usage.wired.formattedBytes)
                legendItem(color: .purple, label: "Compressed", value: usage.compressed.formattedBytes)
            }
            HStack {
                Text("\(usage.used.formattedBytes) of \(usage.total.formattedBytes)")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 4) {
                    Circle().fill(pressureColor).frame(width: 6, height: 6)
                    Text(pressureText)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var memorySegments: [(value: Double, color: Color)] {
        guard usage.total > 0 else { return [] }
        let t = Double(usage.total)
        return [
            (Double(usage.app) / t, .blue),
            (Double(usage.wired) / t, .orange),
            (Double(usage.compressed) / t, .purple),
        ]
    }

    private var pressureColor: Color {
        switch usage.pressure {
        case .normal: return .green
        case .warning: return .yellow
        case .critical: return .red
        }
    }

    private var pressureText: String {
        switch usage.pressure {
        case .normal: return "Normal"
        case .warning: return "Warning"
        case .critical: return "Critical"
        }
    }

    private func legendItem(color: Color, label: String, value: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text("\(label) \(value)")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
    }
}

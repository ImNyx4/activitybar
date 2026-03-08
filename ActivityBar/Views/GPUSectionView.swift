import SwiftUI

struct GPUSectionView: View {
    let usage: GPUUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(icon: "gpu", title: "GPU", value: "\(usage.utilization)%")
            UsageBarView(value: Double(usage.utilization) / 100, color: gpuColor)
        }
    }

    private var gpuColor: Color {
        if usage.utilization > 80 { return .red }
        if usage.utilization > 50 { return .yellow }
        return .green
    }
}

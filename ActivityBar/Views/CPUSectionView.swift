import SwiftUI

struct CPUSectionView: View {
    let usage: CPUUsage
    let cores: [CPUCoreUsage]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 8)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(icon: "cpu", title: "CPU", value: usage.totalUsage.formattedPercent)
            UsageBarView(value: usage.totalUsage / 100, color: cpuColor)
            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Circle().fill(.blue).frame(width: 6, height: 6)
                    Text("User \(usage.user.formattedPercent)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 4) {
                    Circle().fill(.red).frame(width: 6, height: 6)
                    Text("System \(usage.system.formattedPercent)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            if !cores.isEmpty {
                LazyVGrid(columns: columns, spacing: 3) {
                    ForEach(cores) { core in
                        UsageBarView(value: core.usage / 100, color: coreColor(core.usage))
                            .frame(height: 12)
                    }
                }
            }
        }
    }

    private var cpuColor: Color {
        if usage.totalUsage > 80 { return .red }
        if usage.totalUsage > 50 { return .yellow }
        return .green
    }

    private func coreColor(_ usage: Double) -> Color {
        if usage > 80 { return .red }
        if usage > 50 { return .orange }
        return .blue
    }
}

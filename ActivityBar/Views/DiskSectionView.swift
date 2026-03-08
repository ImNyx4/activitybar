import SwiftUI

struct DiskSectionView: View {
    let usage: DiskUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(icon: "internaldrive", title: "Disk", value: "")
            ForEach(usage.volumes) { vol in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(vol.name)
                            .font(.system(size: 11))
                        Spacer()
                        Text("\(vol.usedPercentage)%")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    UsageBarView(value: Double(vol.usedPercentage) / 100, color: diskColor(vol.usedPercentage))
                    HStack {
                        Text("\(vol.used.formattedBytes) used")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(vol.free.formattedBytes) free")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if usage.readSpeed > 0 || usage.writeSpeed > 0 {
                HStack(spacing: 16) {
                    HStack(spacing: 4) {
                        Text("R:").font(.system(size: 10)).foregroundStyle(.secondary)
                        Text(usage.readSpeed.formattedSpeed)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 4) {
                        Text("W:").font(.system(size: 10)).foregroundStyle(.secondary)
                        Text(usage.writeSpeed.formattedSpeed)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func diskColor(_ percentage: Int) -> Color {
        if percentage > 90 { return .red }
        if percentage > 75 { return .orange }
        return .blue
    }
}

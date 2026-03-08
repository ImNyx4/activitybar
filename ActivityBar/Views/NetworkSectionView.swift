import SwiftUI

struct NetworkSectionView: View {
    let usage: NetworkUsage
    let downloadHistory: [Double]
    let uploadHistory: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(icon: "network", title: "Network", value: "")
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("↓ Download")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(usage.downloadSpeed.formattedSpeed)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("↑ Upload")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(usage.uploadSpeed.formattedSpeed)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }
                Spacer()
            }
            if !downloadHistory.isEmpty {
                SparklineView(data: downloadHistory, color: .blue, height: 20)
            }
        }
    }
}

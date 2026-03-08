import SwiftUI

struct PopoverView: View {
    @ObservedObject var viewModel: SystemViewModel
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            if showSettings {
                SettingsView(viewModel: viewModel, showSettings: $showSettings)
            } else {
                mainContent
            }
        }
        .frame(width: 320)
    }

    private var mainContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                if viewModel.cpuEnabled {
                    CPUSectionView(usage: viewModel.cpu, cores: viewModel.cpuCores)
                    Divider().opacity(0.3)
                }
                if viewModel.memoryEnabled {
                    MemorySectionView(usage: viewModel.memory)
                    Divider().opacity(0.3)
                }
                if viewModel.gpuEnabled {
                    GPUSectionView(usage: viewModel.gpu)
                    Divider().opacity(0.3)
                }
                if viewModel.networkEnabled {
                    NetworkSectionView(
                        usage: viewModel.network,
                        downloadHistory: viewModel.downloadHistory,
                        uploadHistory: viewModel.uploadHistory
                    )
                    Divider().opacity(0.3)
                }
                if viewModel.diskEnabled {
                    DiskSectionView(usage: viewModel.disk)
                }
            }
            .padding(16)
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button(action: { showSettings = true }) {
                    Image(systemName: "gear")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)
        }
    }
}

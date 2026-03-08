import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var viewModel: SystemViewModel
    @Binding var showSettings: Bool
    @AppStorage("refreshInterval") private var refreshInterval: Double = 3.0
    @AppStorage("launchAtLogin") private var launchAtLogin: Bool = false
    @AppStorage("cpuEnabled") private var cpuEnabled = true
    @AppStorage("memoryEnabled") private var memoryEnabled = true
    @AppStorage("gpuEnabled") private var gpuEnabled = true
    @AppStorage("networkEnabled") private var networkEnabled = true
    @AppStorage("diskEnabled") private var diskEnabled = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button(action: { showSettings = false }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                Text("Settings")
                    .font(.system(size: 14, weight: .medium))
                Spacer()
            }
            .padding(.bottom, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text("Refresh Interval")
                    .font(.system(size: 12, weight: .medium))
                Picker("", selection: $refreshInterval) {
                    Text("1s").tag(1.0)
                    Text("2s").tag(2.0)
                    Text("3s").tag(3.0)
                    Text("5s").tag(5.0)
                    Text("10s").tag(10.0)
                }
                .pickerStyle(.segmented)
                .onChange(of: refreshInterval) { _ in
                    viewModel.refreshInterval = refreshInterval
                    viewModel.restart()
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Metrics")
                    .font(.system(size: 12, weight: .medium))
                Toggle("CPU", isOn: $cpuEnabled)
                    .toggleStyle(.switch)
                Toggle("Memory", isOn: $memoryEnabled)
                    .toggleStyle(.switch)
                Toggle("GPU", isOn: $gpuEnabled)
                    .toggleStyle(.switch)
                Toggle("Network", isOn: $networkEnabled)
                    .toggleStyle(.switch)
                Toggle("Disk", isOn: $diskEnabled)
                    .toggleStyle(.switch)
            }

            Toggle("Launch at Login", isOn: $launchAtLogin)
                .toggleStyle(.switch)
                .onChange(of: launchAtLogin) { newValue in
                    do {
                        if newValue {
                            try SMAppService.mainApp.register()
                        } else {
                            try SMAppService.mainApp.unregister()
                        }
                    } catch {
                        print("Launch at login error: \(error)")
                    }
                }

            Spacer()

            HStack {
                Spacer()
                let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
                Text("Activity Bar v\(version)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(16)
        .frame(width: 320, height: 480)
    }
}

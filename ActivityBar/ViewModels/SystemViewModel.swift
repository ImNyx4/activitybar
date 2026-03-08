import Foundation
import SwiftUI
import Combine

final class SystemViewModel: ObservableObject {
    @Published var cpu: CPUUsage = .zero
    @Published var cpuCores: [CPUCoreUsage] = []
    @Published var memory: MemoryUsage = .zero
    @Published var gpu: GPUUsage = .zero
    @Published var network: NetworkUsage = .zero
    @Published var disk: DiskUsage = .zero
    @Published var downloadHistory: [Double] = []
    @Published var uploadHistory: [Double] = []

    @AppStorage("cpuEnabled") var cpuEnabled = true
    @AppStorage("memoryEnabled") var memoryEnabled = true
    @AppStorage("gpuEnabled") var gpuEnabled = true
    @AppStorage("networkEnabled") var networkEnabled = true
    @AppStorage("diskEnabled") var diskEnabled = true
    @AppStorage("refreshInterval") var refreshInterval: Double = 3.0

    private let cpuMonitor = CPUMonitor()
    private let memoryMonitor = MemoryMonitorService()
    private let gpuMonitor = GPUMonitor()
    private let networkMonitor = NetworkMonitor()
    private let diskMonitor = DiskMonitor()

    private let pollQueue = DispatchQueue(label: "com.sihan.activitybar.poll", qos: .utility)
    private var timer: Timer?
    private var rotationTimer: Timer?
    private var rotationIndex = 0
    private let maxHistorySize = 60

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        rotationTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.advanceRotation()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        rotationTimer?.invalidate()
        rotationTimer = nil
    }

    func restart() {
        stop()
        start()
    }

    func refresh() {
        pollQueue.async { [weak self] in
            guard let self else { return }
            let cpu = self.cpuMonitor.poll()
            let cores = self.cpuMonitor.pollPerCore()
            let mem = self.memoryMonitor.poll()
            let gpu = self.gpuMonitor.poll()
            let net = self.networkMonitor.poll()
            let disk = self.diskMonitor.poll()

            DispatchQueue.main.async {
                self.cpu = cpu
                self.cpuCores = cores
                self.memory = mem
                self.gpu = gpu
                self.network = net
                self.disk = disk
                self.downloadHistory.append(Double(net.downloadSpeed))
                self.uploadHistory.append(Double(net.uploadSpeed))
                if self.downloadHistory.count > self.maxHistorySize {
                    self.downloadHistory.removeFirst()
                }
                if self.uploadHistory.count > self.maxHistorySize {
                    self.uploadHistory.removeFirst()
                }
            }
        }
    }

    func allRotationTexts() -> [String] {
        var texts: [String] = []
        if cpuEnabled {
            texts.append("CPU \(cpu.totalUsage.formattedPercent)")
        }
        if memoryEnabled {
            texts.append("MEM \(memory.usedPercentage)%")
        }
        if gpuEnabled {
            texts.append("GPU \(gpu.utilization)%")
        }
        if networkEnabled {
            texts.append("↓\(network.downloadSpeed.formattedSpeed) ↑\(network.uploadSpeed.formattedSpeed)")
        }
        if diskEnabled, let vol = disk.volumes.first {
            texts.append("SSD \(vol.usedPercentage)%")
        }
        return texts
    }

    func currentRotationText() -> String {
        let texts = allRotationTexts()
        guard !texts.isEmpty else { return "—" }
        return texts[rotationIndex % texts.count]
    }

    func advanceRotation() {
        let texts = allRotationTexts()
        guard !texts.isEmpty else { return }
        rotationIndex = (rotationIndex + 1) % texts.count
    }
}

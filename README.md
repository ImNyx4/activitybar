# Activity Bar

A lightweight macOS menu bar app that monitors your system in real time — CPU, Memory, GPU, Network, and Disk.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Menu bar display** — rotating text cycles through CPU, Memory, and GPU usage
- **Detailed popover** — click to see all metrics at a glance
- **CPU** — total and per-core usage with color-coded grid
- **Memory** — used/wired/compressed breakdown with segmented bar, pressure indicator
- **GPU** — utilization percentage via IOKit (Apple Silicon + Intel)
- **Network** — upload/download speeds with sparkline history
- **Disk** — per-volume space usage, read/write throughput
- **Settings** — configurable refresh interval (1–10s), toggle individual metrics, launch at login

## Install

1. Download `ActivityBar.dmg` from [Releases](../../releases/latest)
2. Open the DMG and drag **Activity Bar** to **Applications**
3. Launch from Applications

> Since the app is ad-hoc signed, you may need to right-click → Open on first launch.

## Build from Source

**Requirements:** Xcode 15+, [XcodeGen](https://github.com/yonaskolb/XcodeGen)

```bash
xcodegen generate
xcodebuild -project ActivityBar.xcodeproj \
    -scheme ActivityBar \
    -configuration Release \
    -derivedDataPath build/derived \
    build
```

The built app is at `build/derived/Build/Products/Release/ActivityBar.app`.

### Build DMG

Requires the shared [dmg-builder](https://github.com/ImNyx4/dmg-builder) at `~/Projects/dmg-builder/` and `brew install create-dmg`.

```bash
./build-dmg.sh
```

## How It Works

All monitoring uses native macOS APIs — no third-party dependencies, no polling external processes:

| Metric | API |
|-|-|
| CPU | `host_processor_info()` with `PROCESSOR_CPU_LOAD_INFO` (per-core delta) |
| Memory | `host_statistics64()` with `HOST_VM_INFO64`, `kern.memorystatus_level` for pressure |
| GPU | IOKit `IOAccelerator` PerformanceStatistics |
| Network | `getifaddrs()` AF_LINK byte counters (delta for speed) |
| Disk space | `URL.resourceValues` with `volumeAvailableCapacityForImportantUsage` (APFS-accurate) |
| Disk I/O | IOKit `IOBlockStorageDriver` Statistics |

## License

MIT

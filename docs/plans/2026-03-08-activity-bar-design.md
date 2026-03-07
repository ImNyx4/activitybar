# Activity Bar — Design Document

**Date:** 2026-03-08
**Status:** Approved

## Overview

Activity Bar is a lightweight macOS menu bar app that monitors CPU, Memory, GPU, Network, and Disk in real time. Single menu bar icon with rotating text display, detail popover on click.

## Architecture

- **Type:** LSUIElement menu bar app (no dock icon)
- **Stack:** Pure Swift + SwiftUI, Mach/IOKit/IOReport APIs, zero dependencies
- **Build:** xcodegen, ad-hoc signing, macOS 13.0+
- **Pattern:** ObservableObject + Combine, single Timer publisher, background polling queue

### Component Map

```
ActivityBar/
├── App/
│   ├── ActivityBarApp.swift          — @main entry, LSUIElement
│   └── MenuBarController.swift       — NSStatusItem + NSPopover + rotation logic
├── Services/
│   ├── SystemMonitor.swift           — Protocol: start/stop/poll
│   ├── CPUMonitor.swift              — host_processor_info(), per-core + total
│   ├── MemoryMonitor.swift           — host_statistics64(), pressure events
│   ├── GPUMonitor.swift              — IOReport/IOAccelerator for Apple Silicon
│   ├── NetworkMonitor.swift          — getifaddrs() + byte counter diffs
│   └── DiskMonitor.swift             — statvfs() + IOKit disk activity
├── Models/
│   ├── CPUUsage.swift
│   ├── MemoryUsage.swift
│   ├── GPUUsage.swift
│   ├── NetworkUsage.swift
│   └── DiskUsage.swift
├── ViewModels/
│   └── SystemViewModel.swift         — Aggregates all monitors, drives UI
├── Views/
│   ├── PopoverView.swift             — Main container with sections
│   ├── CPUSectionView.swift
│   ├── MemorySectionView.swift
│   ├── GPUSectionView.swift
│   ├── NetworkSectionView.swift
│   ├── DiskSectionView.swift
│   └── SettingsView.swift
├── Helpers/
│   └── Formatting.swift              — Bytes, percentages, speeds
└── Info.plist
```

## Data Collection Algorithms

### CPU — `host_processor_info()`
- `HOST_PROCESSOR_CPU_LOAD_INFO` → per-core ticks (user, system, nice, idle)
- Diff between two samples → percentages
- Total CPU = weighted average across all cores
- Same data source as Activity Monitor

### Memory — `host_statistics64()`
- `used = total - (free + speculative + external + purgeable)`
- Matches Activity Monitor formula (uses `external_page_count`, not `inactive_count`)
- Breakdown: app, wired, compressed
- Pressure: `DispatchSource.makeMemoryPressureSource`

### GPU — IOReport framework
- `IOReportCopyChannelsInGroup("GPU Energy")` for Apple Silicon
- Two snapshots → delta → percentage of GPU active residency
- Same approach as `powermetrics` / `asitop`
- Intel fallback: IOKit `IOAccelerator` class utilization counter

### Network — `getifaddrs()`
- Sum `ifi_ibytes` / `ifi_obytes` for active interfaces (skip lo0, bridge, utun)
- Diff ÷ time interval → bytes/sec
- Auto-scaling display: KB/s, MB/s, GB/s

### Disk
- **Space:** `statvfs()` on mounted volumes — total, used, free
- **Activity:** IOKit `IOBlockStorageDriver` statistics — bytes read/written diffs

## Menu Bar Display

- Single `NSStatusItem` with `NSAttributedString`
- Rotates through enabled metrics: `CPU 34%` → `MEM 67%` → `GPU 12%` → `↓2.1 ↑0.3 MB/s` → `SSD 42%`
- Default rotation: 3 seconds
- Small monospace font, dimmer label prefix for hierarchy
- Updates only when value changes (string comparison skip)

## Popover UI

- Minimal/clean Apple style, light/dark adaptive
- ~320pt wide, dynamic height
- Stacked sections, each with SF Symbol icon:
  - **CPU:** Total % bar, per-core mini bar grid, system vs user split
  - **Memory:** Segmented bar (app/wired/compressed/free), pressure indicator, total GB
  - **GPU:** Usage bar with percentage
  - **Network:** ↓/↑ speeds, sparkline history (ring buffer, 60 samples)
  - **Disk:** Space bar per volume, read/write throughput
- Bottom: gear icon → Settings

## Settings

- Refresh interval: 1s, 2s, 3s (default), 5s, 10s
- Enabled metrics: toggles for CPU/MEM/GPU/NET/DISK
- Launch at login (SMAppService)
- About section with version

## Performance

- Single `Timer.publish` drives all monitors
- All system calls on `DispatchQueue(qos: .utility)`
- Results coalesced → single `@Published` update → one UI render
- Sparkline: fixed ring buffer (60 samples)
- Models are structs, lazy popover init
- Target: <0.5% CPU at rest, <5MB binary

## Decisions

- **Separate app from RamBar** — keeps each app focused
- **Approach A (pure Mach/IOKit)** — accuracy, zero deps, best performance
- **Single icon + rotation** — minimal menu bar footprint
- **No Bluetooth monitoring** — out of scope
- **No rotation speed setting** — sensible 3s default

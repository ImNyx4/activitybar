import AppKit
import SwiftUI
import Combine

final class MenuBarController {
    private var statusItem: NSStatusItem
    private var popover: NSPopover
    let viewModel: SystemViewModel
    private var cancellables = Set<AnyCancellable>()

    init() {
        viewModel = SystemViewModel()

        statusItem = NSStatusBar.system.statusItem(withLength: 155)
        popover = NSPopover()

        popover.contentSize = NSSize(width: 320, height: 480)
        popover.behavior = .transient
        popover.animates = true

        if let button = statusItem.button {
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
            button.alignment = .center
            button.title = "AB —"
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        // Lazy popover content — only created on first use
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(viewModel: viewModel)
        )

        // Update menu bar text whenever any metric changes
        Publishers.CombineLatest3(
            viewModel.$cpu,
            viewModel.$memory,
            viewModel.$gpu
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _, _, _ in
            self?.updateStatusTitle()
        }
        .store(in: &cancellables)

        viewModel.start()
    }

    private func updateStatusTitle() {
        let text = viewModel.currentRotationText()
        if statusItem.button?.title != text {
            statusItem.button?.title = text
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            popover.performClose(sender)
        } else if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
